#!/bin/bash
set -euo pipefail

LOG="/var/log/firstboot-network.log"

echo "[$(date)] Iniciando first-boot de rede..." | tee -a "$LOG"

# -------------------------------------------------------------------
# 1) Descobrir IP e gateway que o installer colocou na ens192
# -------------------------------------------------------------------

# IP em CIDR (ex: 192.168.79.143/24)
IP_CIDR="$(ip -4 addr show dev ens192 | awk '/inet / {print $2; exit}' || true)"
# Gateway (ex: 192.168.79.254)
GW="$(ip route | awk '/default/ && $5 == "ens192" {print $3; exit}' || true)"

if [[ -z "${IP_CIDR}" ]]; then
    echo "Não encontrei IP em ens192, usando fallback 192.168.79.143/24" | tee -a "$LOG"
    IP_CIDR="192.168.79.143/24"
fi

if [[ -z "${GW}" ]]; then
    echo "Não encontrei gateway para ens192, usando fallback 192.168.79.254" | tee -a "$LOG"
    GW="192.168.79.254"
fi

echo "Usando IP ${IP_CIDR} e gateway ${GW} para vmbr0.30" | tee -a "$LOG"

# -------------------------------------------------------------------
# 2) Checar se as interfaces existem
# -------------------------------------------------------------------
for IFACE in ens192 ens161; do
    if ! ip link show "$IFACE" &>/dev/null; then
        echo "ERRO: Interface $IFACE não encontrada. Abortando." | tee -a "$LOG"
        exit 1
    fi
done

# -------------------------------------------------------------------
# 3) Backup do /etc/network/interfaces
# -------------------------------------------------------------------
if [[ -f /etc/network/interfaces ]]; then
    BKP="/etc/network/interfaces.bak-$(date +%F-%H%M%S)"
    cp /etc/network/interfaces "$BKP"
    echo "Backup de /etc/network/interfaces em $BKP" | tee -a "$LOG"
fi

# -------------------------------------------------------------------
# 4) Escrever nova configuração de rede
# -------------------------------------------------------------------
cat > /etc/network/interfaces <<EOF
# Loopback interface
auto lo
iface lo inet loopback

# Interfaces físicas
iface ens192 inet manual  # 10GbE
iface ens161 inet manual  # 10GbE

# Bond0: 10GbE ativo / 1GbE backup (Management)
auto bond0
iface bond0 inet manual
    bond-slaves ens192 ens161
    bond-miimon 100
    bond-mode active-backup
    bond-primary ens192

# Bridge vmbr0 sobre bond0 (VLAN-aware para VLAN 30)
auto vmbr0
iface vmbr0 inet manual
    bridge-ports bond0
    bridge-stp off
    bridge-fd 0
    bridge-vlan-aware yes
    bridge-vids 30

# Sub-interface para Management VLAN 30
auto vmbr0.30
iface vmbr0.30 inet static
    address ${IP_CIDR}
    gateway ${GW}
EOF

echo "Nova configuração escrita em /etc/network/interfaces" | tee -a "$LOG"

# -------------------------------------------------------------------
# 5) Garantir que o módulo bonding sobe no boot
# -------------------------------------------------------------------
mkdir -p /etc/modules-load.d
echo "bonding" > /etc/modules-load.d/bonding.conf
echo "Módulo bonding configurado em /etc/modules-load.d/bonding.conf" | tee -a "$LOG"

# -------------------------------------------------------------------
# 6) Ajustar /etc/hosts para apontar pro IP novo
# -------------------------------------------------------------------
FQDN="$(hostname -f 2>/dev/null || hostname)"
SHORT="$(hostname -s 2>/dev/null || echo "${FQDN%%.*}")"

if grep -qE '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' /etc/hosts; then
    sed -i "0,/^[0-9]\+\.[0-9]\+\.[0-9]\+\.[0-9]\+/s//${IP_CIDR%/*} ${FQDN} ${SHORT}/" /etc/hosts || true
else
    echo "${IP_CIDR%/*} ${FQDN} ${SHORT}" >> /etc/hosts
fi

# -------------------------------------------------------------------
# 7) Reiniciar rede
# -------------------------------------------------------------------
echo "Reiniciando serviço de rede..." | tee -a "$LOG"
if systemctl restart networking 2>>"$LOG"; then
    echo "Rede reiniciada via systemd." | tee -a "$LOG"
else
    echo "Falha em systemctl restart networking, tentando ifup -a..." | tee -a "$LOG"
    ifup -a || true
fi

echo "[$(date)] First-boot de rede concluído." | tee -a "$LOG"
exit 0
