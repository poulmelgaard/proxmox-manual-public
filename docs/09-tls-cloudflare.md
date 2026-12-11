# 9. TLS-certifikater via Cloudflare på private noder

Ja. Med ACME **DNS-01** opretter Proxmox midlertidigt en offentlig TXT-post via Cloudflare API. Let's Encrypt validerer ejerskab ved at slå TXT-posten op og udsteder certifikatet, som Proxmox installerer. VE-noderne og PDM kan beholde private IP-adresser. Brug ingen portforwarding, og lad administratorer tilgå managementnettet via LAN eller VPN. Cloudflare leverer DNS-valideringen, og Let's Encrypt leverer certifikatet.

## Forudsætninger

- Brug et registreret domæne under din kontrol med offentlig autoritativ DNS i Cloudflare. Erstat eksempelnavnene med dine egne, fx `pve01.mgmt.example.net`, `pve02`, `pve03` og `pdm01` under samme subdomæne.
- Brug intern DNS eller split-DNS, så navnene peger på de private management-IP'er for LAN- og VPN-klienter. Offentlige A- og AAAA-poster er valgfrie for DNS-01. En offentlig TXT-post under `_acme-challenge.<værtsnavn>` skal kunne ses af certifikatudstederen.
- Tillad udgående HTTPS fra de systemer, der udsteder og fornyer certifikater, til Cloudflare API og Let's Encrypt. Sørg for fungerende DNS og tidssynkronisering.
- Offentligt betroede certifikater kan gøre værtsnavne synlige i Certificate Transparency. Brug en intern CA med en betroet rod på klienterne, hvis navnene også skal holdes private.

[Let's Encrypt DNS-01](https://letsencrypt.org/docs/challenge-types/), [Certificate Transparency](https://letsencrypt.org/docs/ct-logs/)

## Cloudflare og Proxmox VE

1. Opret et Cloudflare API-token med **Zone → DNS → Edit** begrænset til præcis den relevante zone. Kopiér zonens **Zone ID**. Et DNS-token for en zone kan ændre andre DNS-poster i samme zone, så brug en særskilt valideringszone med ACME-alias, hvis rettighederne skal begrænses yderligere. Gem tokenet i en adgangskodeboks.
2. Åbn **Datacenter → ACME** i VE og registrér en ACME-konto. Vælg gerne Let's Encrypt staging til første validering. Staging-certifikatets kæde er beregnet til test. Skift til en produktionskonto for at få en betroet kæde.
3. Tilføj en **DNS**-challenge med DNS API **Cloudflare** (`cf`). Angiv værdierne herunder i pluginets felter. Konto og plugin kan genbruges på klyngens VE-noder.
4. På hver node, åbn **System → Certificates** og konfigurér node-FQDN under ACME med Cloudflare-pluginet. Vælg **Order Certificates Now**. Gennemgå opgaveloggen, og gentag for hver node. Brug samme FQDN i browseren som i certifikatet, fx `https://pve01.mgmt.example.net:8006`.
5. Behold Proxmox-klyngens egne CA-filer og nodecertifikater, som den bruger internt. ACME-certifikatet bruges af webproxyen.

```text
CF_Token=<hemmeligt API-token>
CF_Zone_ID=<Cloudflare Zone ID>
```

[Cloudflare API-tokens](https://developers.cloudflare.com/fundamentals/api/get-started/create-token/), [Cloudflare-pluginets felter](https://github.com/acmesh-official/acme.sh/wiki/dnsapi), [Proxmox VE pvenode og ACME](https://pve.proxmox.com/pve-docs/pvenode.1.html)

## Datacenter Manager og kontrol

I PDM oprettes en separat ACME-konto og DNS-plugin under **Certificates → ACME Accounts/Challenges**. Brug gerne et særskilt zonebegrænset token til PDM. Vælg PDM's FQDN og bestil certifikatet. Åbn PDM via det samme navn på TCP 8443. I **Remotes** bruges VE-nodernes certifikatnavne som endpoints. Ved skift fra selvsignerede certifikater til offentligt betroede certifikater fjernes et tidligere fastlåst fingeraftryk efter kontrol af navn og kæde. Dermed kan efterfølgende certifikatfornyelser håndteres via normal TLS-validering.

Kontrollér certifikatets navn, kæde og udløbsdato fra en klient på LAN eller VPN. Eksempel fra en Linux-klient med curl:

```bash
curl -sS -o /dev/null -w '%{http_code}\n' https://pve01.mgmt.example.net:8006/
```

Kontrollér også PDM og alle remote-endpoints. Proxmox fornyer ACME-certifikater automatisk. Overvåg udløbsdato og fornyelsesfejl, og test efter tokenrotation. Ved fejl undersøges tokenets zone og rettigheder, TXT-postens synlighed hos offentlige resolvere og eventuelle CAA-regler, der begrænser udstederen.

[PDM-certifikater](https://pdm.proxmox.com/docs/sysadmin.html#certificate-management), [PDM-tillid til remote-certifikater](https://pdm.proxmox.com/docs/remotes.html)
