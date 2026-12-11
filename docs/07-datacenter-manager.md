# 7. Installér Proxmox Datacenter Manager

Placér PDM på en selvstændig vært eller i en VM. En VM på en separat infrastruktur gør PDM tilgængelig under en fejl i den klynge, som skal administreres. Gem direkte adgang til hver VE-node.

1. Hent PDM 1.2 ISO, kontrollér SHA-256, og start installationsmediet. Ved VM-installation, opret VM med reserverede ressourcer til antallet af remotes og den forventede metrikhistorik.
2. Vælg systemdisk, tidszone, administrator og managementadresse. Eksemplet bruger `pdm01.example.net` på `10.10.10.30/24`. Kontrollér DNS og NTP.
3. Åbn `https://pdm01.example.net:8443`. Installér de aktuelle pakkeopdateringer via den relevante PDM-repository-kanal. Brug et betroet certifikat eller verificér fingeraftrykket via konsollen ved første forbindelse.
4. Under **Remotes** tilføjes en **Proxmox VE**-remote. Brug `prod-dk1` som remote-ID og én nåbar node som første endpoint på TCP 8006. Kontrollér certifikatet og registrér flere tilgængelige node-endpoints for samme remote. Brug én remote pr. klynge.
5. Vælg en dedikeret integrationsidentitet. Brug guidens tokenoprettelse, eller angiv et eksisterende API-token med de nødvendige rettigheder. Begynd med overvågning, og udvid efter de konkrete handlinger, fx konsol, migration eller opdateringer. Gem tokenhemmeligheder i en adgangskodeboks. Tildel også PDM-brugerne rettigheder til de relevante remotes eller remote-mapper.
6. Bekræft inventar, målinger og Ceph-status, hvis Ceph er installeret. Afprøv tab af det første endpoint i et planlagt testvindue. Tilføj eventuelt PBS som sin egen remote via TCP 8007. Selve backupjobbet oprettes i VE.

Brug [TLS med Cloudflare](09-tls-cloudflare.md) til at automatisere certifikater på private endpoints, og se [central identitet, rettigheder og MFA](10-identitet-og-mfa.md) for adgang til PDM og VE.

[Datacenter Manager Administration Guide](https://pdm.proxmox.com/docs/), [PDM 1.2-udgivelsesnoter](https://pdm.proxmox.com/docs/roadmap.html)
