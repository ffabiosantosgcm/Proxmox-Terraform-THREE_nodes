![](screenshots/foto-0.png)

# Proxmox VE 9.0 for Terraform – THREE nodes

Olá! Este guia é voltado para quem deseja instalar três hosts Proxmox VE 9.0 totalmente funcionais em um único host físico ESXi, otimizados para desenvolvimento e uso em laboratório.

O projeto combina:

- **Terraform + vSphere Provider** para criação automática das VMs no ESXi (nested virtualization);
- **Proxmox Automated Installation** usando [answer.toml](https://pve.proxmox.com/wiki/Automated_Installation#Network_Section) em formato TOML;
- **Script de `first-boot`** embutido na ISO, responsável por ajustar a configuração de rede final (bond, bridge e VLAN).

Com um único `terraform apply`, o ambiente cria:

- 3 VMs Proxmox VE (nós de cluster) rodando em modo nested no ESXi;
- Cada VM com múltiplas interfaces de rede (mgmt, Ceph, etc.) já ligadas aos portgroups corretos;
- Configuração de rede automaticamente aplicada no primeiro boot (bond0, vmbr0, VLAN de management, IP estático e gateway).

O objetivo é fornecer uma base repetível para laboratórios de Proxmox, testes de cluster, Ceph e automação, sem precisar instalar e configurar tudo manualmente a cada vez.

Proxmox THREE nodes

![](screenshots/foto-1.png)

## Tabela de Conteúdos

* [Mudanças](#Mudanças)
* [Lista de Materiais](#Lista-de-Materiais)
* [Requisitos](#Requisitos)
* [Deploy](#Deploy)
* [Blog Referencias](#blog-referencia)

## Mudanças

* **14/12/2025**
  * Release inicial funcional

## Lista de Materiais

 * [1 x Supermicro SYS-5039C-T Xeon - Apenas GABINETE com FONTE](https://store.supermicro.com/us_en/supermicro-superworkstation-mid-tower-sys-5039c-t.html?srsltid=AfmBOoqg-jlaLt4B4O8Uv6wQlf4fHOl5e4NVb-0EC1cDtYLdxYyO_LkP)
 * [1 Placa-Mãe	Supermicro X10DRL-I](https://www.supermicro.com/en/products/motherboard/X10DRL-i)
 * [2 x Processador Intel Xeon E5-2680 v4 (14 núcleos / 28 threads cada, até 3.3 GHz)](https://www.intel.com.br/content/www/br/pt/products/sku/91754/intel-xeon-processor-e52680-v4-35m-cache-2-40-ghz/specifications.html)
 * [1 x Placa de Rede Dual 10gb Intel Oem X540-t2 Pcie-x8 ou Pcie-x16](https://www.google.com/aclk?sa=L&ai=DChsSEwiqq-Ds3eyQAxUlckgAHbJnCj0YACICCAEQGBoCY2U&co=1&ase=2&gclid=CjwKCAiA_dDIBhB6EiwAvzc1cHgfCS9ga9TKgCAC3GL8IOqj4OBEavBsqMWyz9PIFBD7r76fywEhnhoCnlQQAvD_BwE&cid=CAASsAHkaF74vdaNMVBrabSuvLpDFsoxxg01uQ0JxwBSTJ8HQf6iUy4FqAiRHVliTOfsQTxrLYKIiY0POIrasS_QLdZMJW1Nl9KdCsHaob6ibMi9-EYdvO0sW9j8rJ970NQSJC4RZXQvZwcv9POhKEwr5KbZQw0_NPvxxVMip3GbsX6NCqc08Fsd0qYSAkBAZvSironqGLNbVL4a4hEuinwPJP3DK8BSqcK7TYuS5DETFdv_6A&cce=2&category=acrcp_v1_32&sig=AOD64_10iMXVps5IYMg-aotW5vefmencmA&ctype=5&q=&nis=4&ved=2ahUKEwjt3dbs3eyQAxWoQ7gEHUxMCrkQ9aACKAB6BAgKECQ&adurl=)
 * 6 x Samsung 64GB Kit (6x64GB) DDR4 ECC Registrada
 * 1 x Kingston SKC600/256G 256GB preto para Instalação Local do ESX VMFS datastore
 * [1 x SSD M.2 2280 512GB PCIe Gen 3x4 NVMe Hikvision](https://a.co/d/01hBflu)
 * [1 x WD_BLACK, SSD SN850x 2TB NVMe M.2 2280](https://a.co/d/8euZAtv)
 * [1 x MikroTik CRS304-4XG-IN](https://amzn.to/44J1rt4)

## Requisitos

* VLAN TRUNK no portgroup VMware

![](screenshots/foto-1.1.png)

* Minimum VLANs (30, 90, 91, 92)
* MTU 9000 VLANS

| VLAN       | Role                | IP Address  | Network                                 |
|------------|---------------------|-------------|------------------------------------------|
| 30         | management                          | 192.168.79.254/24  | 192.168.79.0                        |
| 90         | ceph                                | 10.10.90.1/24      | 10.10.90.0                          |
| 91         | container                           | 10.10.91.1/24      | 10.10.91.0                          |
| 92         | VMs                                 | 10.10.92.1/24      | 10.10.92.0                          |


* Instalando assistente proxmox em SO Linux de referência

```console
apt install -y ca-certificates wget gnupg

wget -O /usr/share/keyrings/proxmox-archive-keyring.gpg \ https://enterprise.proxmox.com/debian/proxmox-archive-keyring-trixie.gpg

cat > /etc/apt/sources.list.d/proxmox.sources <<'EOF'
Types: deb
URIs: http://download.proxmox.com/debian/pve
Suites: trixie
Components: pve-no-subscription
Signed-By: /usr/share/keyrings/proxmox-archive-keyring.gpg
EOF

apt install -y proxmox-auto-install-assistant xorriso curl
```
* Baixe a iso do proxmox ve 9.0 no diretório scripts

```console
wget https://enterprise.proxmox.com/iso/proxmox-ve_9.1-1.iso
```

* Criando e movendo isos

```console
# Nó 1
proxmox-auto-install-assistant prepare-iso ./proxmox-ve_9.1-1.iso \
  --fetch-from iso \
  --answer-file ./answer-proxmox141.toml \
  --on-first-boot ./firstboot_proxmox141.sh

mv proxmox-ve_9.1-1-auto-from-iso.iso /srv/Automação_Nested_v2_terraform/proxmox_ve_9/proxmox141/proxmox-ve_9.1-1.iso-auto-proxmox141.iso

# Nó 2
proxmox-auto-install-assistant prepare-iso ./proxmox-ve_9.1-1.iso \
  --fetch-from iso \
  --answer-file ./answer-proxmox142.toml \
  --on-first-boot ./firstboot_proxmox142.sh

mv proxmox-ve_9.1-1-auto-from-iso.iso /srv/Automação_Nested_v2_terraform/proxmox_ve_9/proxmox142/proxmox-ve_9.1-1.iso-auto-proxmox142.iso

# Nó 3
proxmox-auto-install-assistant prepare-iso ./proxmox-ve_9.1-1.iso \
  --fetch-from iso \
  --answer-file ./answer-proxmox143.toml \
  --on-first-boot ./firstboot_proxmox143.sh

mv proxmox-ve_9.1-1-auto-from-iso.iso /srv/Automação_Nested_v2_terraform/proxmox_ve_9/proxmox143/proxmox-ve_9.1-1.iso-auto-proxmox143.iso
```
* Faça o upload das ISOs para o datastore do servidor ESXi.

## Deploy terraform

![](screenshots/foto-2.png)

1. Instale o terraform na sua distribuição favorita ou no seu windows favorito

2. Entre no diretório terraform e execute:

```console
terraform init - baixando provedor vmware vsphere
terraform plan - para ver o planejamento
terraform apply - para iniciar o deploy
terraform destroy - para destruir o projeto
```
![](screenshots/foto-3.png)

3. Instalação em andamento de um dos nodes

![](screenshots/foto-4.png)

4. A configuração de rede pode demorar até 5 minutos para o script firstboot_proxmox14x.sh iniciar

![](screenshots/foto-5.png)

5. Video do deploy

## Artigos Proxmox do Blog Virtualization-Warrior Brasil

* [Você Conhece o Proxmox?](https://virtualizandoaju.com/2024/06/16/voce-conhece-o-proxmox/)
* [Proxmox vs VMware](https://virtualizandoaju.com/2025/05/05/proxmox-vs-vmware/)
* [Passo a Passo da Instalação do Proxmox VE](https://virtualizandoaju.com/2025/05/24/passo-a-passo-da-instalacao-do-proxmox/)
* [Proxmox VE Enterprise Repository](https://virtualizandoaju.com/2025/06/17/proxmox-ve-enterprise-repository/)
* [Proxmox VE Test repository](https://virtualizandoaju.com/2025/06/24/proxmox-ve-test-repository/)
* [GUIA – Proxmox VE 8 Repositórios de Pacotes](https://virtualizandoaju.com/2025/06/24/guia-proxmox-ve-8-repositorios-de-pacotes/)
* [Instalando Proxmox Datacenter Manager 1.0](https://virtualizandoaju.com/2025/12/09/instalando-proxmox-datacenter-manager-1-0/)