# Proxmox VE med HA, Ceph eller ZFS

Dansk drifts- og installationsmanual til et nyt Proxmox-miljø med mindst tre fysiske noder, Proxmox Datacenter Manager og separat backup. Eksemplerne bruger tre x86-64-noder på ét site og én test-VM.

| Komponent | Versionsgrundlag pr. 10. december 2026 |
| --- | --- |
| Proxmox VE | 9.3 |
| Proxmox Datacenter Manager | 1.2 |
| Ceph | Tentacle 20.2, stabil udgave til Proxmox VE 9.3 |
| Proxmox Backup Server | 4.2 |

[Officielle downloads](https://www.proxmox.com/en/downloads/), [Proxmox VE 9.3](https://www.proxmox.com/en/about/company-details/press-releases/proxmox-virtual-environment-9-3), [Datacenter Manager 1.2](https://pdm.proxmox.com/docs/roadmap.html)

1. [Principper for klynge, storage og HA](docs/01-principper.md)
2. [VMware ESXi og vCenter sammenlignet med Proxmox](docs/02-vmware-og-proxmox.md)
3. [Overordnet arkitektur og rækkefølge](docs/03-arkitektur.md)
4. [Installér Proxmox VE og opret klyngen](docs/04-installation-klynge.md)
5. [Installér Ceph og klargør delt VM-lager](docs/05-ceph.md)
6. [Klargør ZFS og replikér VM-diske](docs/06-zfs.md)
7. [Installér Proxmox Datacenter Manager](docs/07-datacenter-manager.md)
8. [Aktivér HA, konfigurér backup og gennemfør accepttest](docs/08-ha-og-drift.md)
9. [Udsted TLS-certifikater via Cloudflare på private noder](docs/09-tls-cloudflare.md)
10. [Opsæt central identitet, rettigheder og MFA](docs/10-identitet-og-mfa.md)
11. [Planlæg VLAN, firewall og fjernadgang via VPN](docs/11-netvaerk-firewall-vpn.md)
12. [Automatisér VM-oprettelse med Terraform og Ansible](docs/12-terraform-og-ansible.md)
13. [Migrér fra Hyper-V og VMware til Proxmox VE](docs/13-migration-hyperv-vmware.md)

Det komplette [Terraform- og Ansible-eksempel](examples/terraform-ansible/README.md) indeholder konfiguration, inventory-skabelon og playbook.

Kapitel 5 og 6 er separate installationsspor. Et miljø kan anvende begge til forskellige gæster, hvis diske og ressourcer er afsat til hvert spor. Den enkelte gæsts diskplacering afgør, hvordan den kan genstartes efter en fejl.
