# Klon og konfigurér en Debian-VM på Proxmox

Eksemplet kloner én VM fra en eksisterende Cloud-Init-skabelon på samme VE-node. Terraform opretter VM'en og genererer et Ansible-inventar ud fra dens IP. Ansible installerer Nginx og validerer svaret lokalt i gæsten. Terraform og Ansible ændrer ikke switch, firewall, klynge eller HA-regler.

## Før du kører

- Brug Terraform 1.6 eller nyere og en Linux- eller WSL-kontrolmaskine med Ansible og OpenSSH. Maskinen skal kunne nå VE på TCP 8006 og VM'en på TCP 22. VM'en skal kunne nå DNS og sine Debian-pakkekilder.
- Klargør en Debian Cloud-Init-skabelon med én bootdisk, én VirtIO-netadapter, et Cloud-Init-drev, en fungerende SSH-server, Python 3, sudo og installeret QEMU Guest Agent. Agenten skal kunne starte ved boot. Brug en frisk skabelon med ryddet Cloud-Init-tilstand og uden gamle SSH-nøgler eller adgangskoder. Skabelonen skal give den Cloud-Init-oprettede bruger sudo uden adgangskode. Sørg for, at boot-ordren starter fra systemdisken.
- Brug et dedikeret Proxmox API-token med de nødvendige rettigheder til læsning af noden, kloning af kildeskabelonen, oprettelse og konfiguration af mål-VM'en, start af VM'en og allokering på storaget. Ved privilege separation skal både bruger og token have passende ACL'er. Følg providerens dokumentation for den aktuelle liste over privilegier.
- Brug et VE-endpoint med et betroet TLS-certifikat. Hav et SSH-nøglepar klar. Terraform læser kun den offentlige nøgle. Den private nøgle bliver på kontrolmaskinen.

[Proxmox Cloud-Init](https://pve.proxmox.com/pve-docs/qm.1.html), [Providerkonfiguration](https://registry.terraform.io/providers/bpg/proxmox/latest/docs)

## Opret VM'en

Kør i denne mappe. Ret `terraform.tfvars` til dit endpoint, skabelonens node og ID, mållager, ledigt VM-ID, IP, gateway og en DNS-resolver, som gæsten kan nå. Eksemplet bruger `vm-rbd`, `vmbr1` og VLAN 110. Systemdiskens størrelse arves fra skabelonen.

```bash
cp terraform.tfvars.example terraform.tfvars
read -rsp 'Proxmox API-token (bruger@realm!token=hemmelighed): ' PROXMOX_VE_API_TOKEN
printf '\n'
export PROXMOX_VE_API_TOKEN

terraform init
terraform fmt -check
terraform validate
terraform plan -out=pilot.tfplan
terraform apply pilot.tfplan
terraform output -raw ansible_inventory > ansible/inventory.yml
unset PROXMOX_VE_API_TOKEN
```

Gennemgå planen før `apply`. Forvent én ny VM. Brug et andet ID ved konflikt. Hvis skabelonen eller lageret afviger fra eksemplet, tjek VM-konsollen, Cloud-Init-drevet og netkortet efter oprettelsen. Før du fjerner state eller afvikler piloten, afgør om VM og data skal bevares. Terraform destroy sletter pilotens administrerede VM.

## Konfigurér VM'en

Indlæs den tilhørende private SSH-nøgle i din SSH-agent. Kontrollér gæstens SSH-værtsnøgle mod det fingeraftryk, du ser via den betroede Proxmox-konsol, fx med `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` i gæsten. Godkend den verificerede værtsnøgle i din lokale `known_hosts`.

```bash
ansible-playbook -i ansible/inventory.yml ansible/site.yml --syntax-check
ansible-playbook -i ansible/inventory.yml ansible/site.yml
ansible-playbook -i ansible/inventory.yml ansible/site.yml
```

På anden kørsel bør der ikke være ændringer i pakke, fil eller tjeneste. HTTP-testen køres i gæsten på loopback, så WAN-firewallreglerne behøver ingen ændringer. Hvis SSH fejler efter en genoprettelse, bekræft gæstens nye nøgle i konsollen, inden den tidligere registrering udskiftes.

De lokale filer med state, plan, miljøværdier og genereret inventory ignoreres af Git. Behold state sikkert, så Terraform kan administrere samme VM næste gang. Læg private SSH-nøgler og tokens i et hemmelighedslager. Undgå personoplysninger i SSH-nøglekommentarer og testværdier, som deles med andre.
