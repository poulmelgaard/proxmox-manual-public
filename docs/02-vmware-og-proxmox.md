# 2. VMware ESXi og vCenter sammenlignet med Proxmox

I en vSphere-installation kører ESXi værternes VM'er, og vCenter Server administrerer værter, klynger og inventar. I Proxmox VE kører hver vært KVM-baserede VM'er og kan også køre LXC-containere. Hver Proxmox VE-node har en webgrænseflade og API, hvorfra man kan administrere VE-klyngen. Datacenter Manager (PDM) kobles ovenpå som et fælles driftslag for flere VE-miljøer og Proxmox Backup Server-instanser.

| Funktion | VMware vSphere | Proxmox VE 9.3 og PDM 1.2 |
| --- | --- | --- |
| Virtualisering | ESXi kører VM'er | Proxmox VE bruger QEMU/KVM til VM'er og LXC til systemcontainere |
| Klyngeadministration | vCenter Server administrerer ESXi-klynger og konfigurerer klyngefunktioner | Proxmox VE administrerer den enkelte klynge fra noderne. PDM samler inventar, målinger og driftsopgaver på tværs af remotes |
| Genstart efter værtsfejl | vSphere HA kan genstarte berettigede VM'er på overlevende værter | Proxmox VE HA Manager genstarter berettigede gæster på egnede noder i samme klynge |
| Planlagt flytning | vMotion til kørende VM'er, Storage vMotion til diskflytning | Online VM-migrering under kompatible forhold og funktioner til diskflytning. PDM kan igangsætte understøttede migrationer mellem remotes |
| Ressourceplacering | DRS bruger klyngens ressourcer og regler til placering og kan automatisere flytning | Proxmox VE har HA-regler, scheduler og Dynamic Load Balancer. Sammenlign konkret regeladfærd, migrationstærskler og kapacitetsstyring |
| Hyperkonvergeret lager | vSAN samler værternes lager og anvender storage policies | Integreret Ceph leverer delt RBD-lager. Lokal ZFS med planlagte kopier er en anden model med et andet RPO |
| Netværk | Standard eller Distributed Switch, afhængigt af løsning og rettigheder | Linux Bridge, VLAN og Proxmox SDN. Gennemgå VLAN, MTU og redundans ved en flytning |

Når en PDM-instans er utilgængelig, kan driftspersonalet bruge VE-klyngens egne grænseflader. HA, quorum og storage i VE-klyngen har egne afhængigheder. Ved en VMware-overgang bør en pilot kontrollere firmwaretype, virtuelle diske, drivere, netkort, VLAN, backup og applikationsstart. Aftal et tilbagerulningspunkt og sørg for, at kun én kopi af den flyttede VM kan skrive til produktionssystemerne.

[Broadcom om vSphere HA og DRS](https://knowledge.broadcom.com/external/article?legacyId=2032901), [vSphere 9.1-funktionsoversigt](https://www.vmware.com/docs/vmw-version-comparison), [Proxmox VE Dynamic Load Balancer](https://www.proxmox.com/en/about/company-details/press-releases), [Datacenter Manager 1.2](https://www.proxmox.com/en/about/company-details/press-releases/proxmox-datacenter-manager-1-2)
