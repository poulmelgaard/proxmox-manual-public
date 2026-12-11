# 12. Terraform og Ansible

Ja, især hvis det samme miljø skal kunne genskabes, eller hvis der løbende oprettes flere VM'er. En pilot giver størst værdi, når klynge, netværk, storage og backup allerede fungerer.

| Trin | Værktøj | Ansvar i piloten |
| --- | --- | --- |
| Klargør grundplatformen | Proxmox VE og PDM | Etablér klynge, HA, storage og en Cloud-Init-skabelon |
| Opret VM'en | Terraform med `bpg/proxmox` | Klon skabelonen, og deklarér CPU, RAM, disk, VLAN, IP og SSH-nøgle |
| Første boot | Cloud-Init | Sæt netværk, bruger og administratorens offentlige SSH-nøgle |
| Konfigurér gæsten | Ansible | Installér pakker, konfigurer tjenester og test, at de svarer |
| Daglig drift | Git og Proxmox | Gennemgå ændringer, kør backup, og verificér effekten efter HA-migrering |

Terraform og Ansible kan begge ændre Proxmox-ressourcer via API'et. Giv hvert felt én ejer. I dette eksempel styrer Terraform VM'en, mens Ansible styrer operativsystemet i den. En GitHub Actions-runner med offentlig internetadgang kan ikke i sig selv nå den private VE-API. Brug en administrativ maskine på LAN/VPN eller en runner med eksplicit privat adgang.

Kør [det komplette eksempel](../examples/terraform-ansible/README.md) for at klone en Cloud-Init-VM, generere inventory og konfigurere gæsten med Ansible.

## Første pilot

1. Opret en Cloud-Init-skabelon i VE og test en manuel klon. Brug fx VM-ID 120 til Terraform-piloten, gæstebro `vmbr1`, VLAN 110 og en ledig IP som `10.10.110.120`. Vælg `vm-rbd` eller `local-zfs-ha` efter lagersporet. Hold pilotens ID adskilt fra HA-testgæst 101.
2. Konfigurér `bpg/proxmox` mod et VE-endpoint på TCP 8006 med gyldig TLS. Brug et særskilt token og begræns ACL'er til de relevante pools, gæster og storage-ressourcer. Fastlås en testet providerversion, og versionér `.terraform.lock.hcl`. Se providerens kloningsvejledning for de aktuelle ressourcefelter og for handlinger, der også kræver SSH.
3. Kør `terraform init`, `terraform validate` og `terraform plan`. Gennemgå oprettelser, ændringer og eventuelle sletninger før `terraform apply`. Kør derefter et nyt plan og forvent ingen uventede ændringer. Hvis Terraform skal overtage en eksisterende VM, importér den og gennemgå planen før første apply.
4. Brug den tildelte IP fra Terraform i Ansible-inventaret. Sørg for, at Ansible faktisk har en tilladt vej til TCP 22 på netop pilot-VM'en, fx fra en afgrænset driftsvært på VM-nettet eller via en bastion med en specifik firewallregel. VPN-eksemplet giver som udgangspunkt kun adgang til managementnettet.
5. Kør Ansible på piloten. Kør playbooken igen og kontrollér, at den er idempotent. Hvis gæsten skal være HA-administreret, afprøv også Terraform-plan efter planlagt migrering og failover. Stop ved en plan, der vil flytte gæsten tilbage eller erstatte den på grund af nodeplacering. Afklar providerens adfærd før anvendelse på HA-gæster.

[Terraform-provider til Proxmox](https://registry.terraform.io/providers/bpg/proxmox/latest/docs), [Providerens kloningsvejledning](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/guides/cloned-vm)

## Lille Ansible-eksempel

Denne playbook installerer og starter QEMU Guest Agent på en Debian-baseret pilot-VM. Gruppen `pve_pilot` skal indeholde den oprettede gæst. Aktivér også Guest Agent i VM'ens Proxmox-konfiguration, hvis agenten skal bruges derfra.

```yaml
- name: Konfigurér pilotgæst
  hosts: pve_pilot
  become: true
  tasks:
    - name: Installér QEMU Guest Agent
      ansible.builtin.apt:
        name: qemu-guest-agent
        state: present
        update_cache: true
        cache_valid_time: 3600

    - name: Start QEMU Guest Agent
      ansible.builtin.systemd_service:
        name: qemu-guest-agent
        state: started
```

Kør først med `ansible-playbook -i inventory.ini pilot.yml --syntax-check`. Prøv derefter `--check`, hvor modulerne understøtter det. Start af en endnu ikke installeret tjeneste kan kræve en rigtig kørsel, fordi check mode ikke installerer pakken. Test playbooken på piloten før bred udrulning.

## Git, tilstand og hemmeligheder

Læg Terraform-konfiguration, lockfil og Ansible-playbooks i Git. Gem Terraform-state og planfiler med begrænset adgang. Ved fælles drift bruges et krypteret backend med låsning og backup. Markering af et Terraform-felt som `sensitive` skjuler det i udskrifter, men værdien kan stadig ligge i state. Indlæs API-tokens og SSH-nøgler fra et hemmelighedslager. Undgå brede produktionsrettigheder og automatisk apply, mens arbejdsgangen afprøves.

[Terraform og følsomme data](https://developer.hashicorp.com/terraform/language/manage-sensitive-data), [Ansible check mode](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_checkmode.html)
