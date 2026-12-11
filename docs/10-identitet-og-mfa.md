# 10. Central identitet, rettigheder og MFA

En central identitetstjeneste håndterer brugerens login. Proxmox administrerer, hvad brugeren må se og gøre via roller og ACL'er. Brug samme identitetskilde i Proxmox VE og Datacenter Manager, hvis de skal have fælles login. Tildel og afprøv rettigheder i begge systemer.

| Situation | Opsætning |
| --- | --- |
| Eksisterende organisation med SSO | Brug OpenID Connect (OIDC), fx Microsoft Entra ID eller Keycloak, og håndhæv MFA i identitetstjenesten |
| Eksisterende Active Directory eller LDAP | Brug AD/LDAP over TLS med certifikatvalidering, og konfigurér en ekstra faktor i Proxmox til de relevante brugere |
| Mindre miljø uden central identitet | Brug navngivne lokale brugere i VE og PDM med WebAuthn eller TOTP |

[Proxmox VE User Management](https://pve.proxmox.com/pve-docs/pveum.1.html), [PDM Authentication & Access Control](https://pdm.proxmox.com/docs/access-control.html)

## Tilslut identitetskilden

1. Behold en testet lokal nødadgang med konsol eller out-of-band management, før du ændrer login. Gem legitimationsoplysninger og eventuelle gendannelseskoder offline.
2. Ved OIDC registreres VE og PDM som klienter hos udbyderen. Brug de præcise redirect-URI'er, som loginflowet kræver, med de HTTPS-navne brugerne åbner. Under **Datacenter → Permissions → Realms** i VE og i PDM's **Realms**-visning tilføjes en OIDC-realm med issuer-URL, klient-ID og eventuel klienthemmelighed. Vælg en stabil brugeridentifikator. Begræns adgang til appen hos udbyderen, før du eventuelt aktiverer automatisk oprettelse.
3. Ved AD/LDAP indtastes katalogserver, base-DN, relevante filtre og en dedikeret read-only bind-konto, hvis kataloget kræver den. Brug LDAPS eller StartTLS, afhængigt af realm og server. Test opslag og den valgte bruger- og gruppemapping med en pilot, inden periodisk synkronisering bruges.
4. Opret grupper eller tildel brugerne de relevante ACL'er. Test konkret gruppemapping for hver realm og hvert produkt. Et vellykket SSO-login giver en identitet, og ACL'erne afgør den effektive adgang.

## Roller og tjenestekonti

- **Overvågning.** Brug fx `PVEAuditor` i VE og `Auditor` i PDM på det relevante område.
- **VM-drift.** Tildel kun de nødvendige handlinger på VE-poolen eller de relevante VM'er. Opret tilsvarende afgrænsede PDM-rettigheder på den relevante remote, mappe eller ressource.
- **Platformadministration.** Begræns ændringer af realms, ACL'er, storage, netværk og klyngekonfiguration til navngivne administratorer. Giv adgang ud fra den opgave, de skal udføre.
- **PDM til VE.** Brug særskilte API-tokens pr. integration og tilstrækkelige VE-ACL'er til de handlinger, PDM skal udføre. Kontrollér både brugerens adgang i PDM og remotetokenets adgang i VE. I VE kan privilege separation afgrænse et token med særskilte ACL'er inden for ejerens rettigheder. PDM har sin egen token- og ACL-model. Opbevar og rotér tokens som hemmeligheder.

## MFA/2FA og accepttest

Ved OIDC håndhæves MFA på begge klienter hos identitetstjenesten. Til lokale og AD/LDAP-baserede brugere kan WebAuthn eller TOTP registreres i de respektive produkter. WebAuthn egner sig til administratorer med sikkerhedsnøgler og kræver en betroet HTTPS-adresse med korrekt origin og relying-party-ID. TOTP kræver korrekt tid. Brug et fast FQDN fra [TLS-kapitlet](09-tls-cloudflare.md), før WebAuthn registreres, og opret en ekstra nøgle eller gendannelseskoder.

1. Log på som pilotbruger i en ny browsersession og bekræft, at login faktisk kræver den valgte faktor eller håndhæves af SSO-politikken.
2. Kontrollér, at en auditor kan læse status, og at forsøg på at ændre gæster eller ACL'er afvises. Prøv de godkendte VM-handlinger med operatørens konto.
3. Fjern en pilots adgang i identitetstjenesten. Prøv nyt login, kontrollér eventuel gruppesynkronisering, og gennemgå aktive sessioner og API-tokens, som har deres egen livscyklus.
4. Afprøv lokal nødadgang i en separat session, før MFA og central identitet rulles ud til de øvrige administratorer. Sørg for, at nødadgangen kan bruges ved udfald af DNS, IdP eller VPN via den planlagte lokale adgangsvej.

En PDM-installation med fungerende SSO ændrer ikke den lokale adgangspolitik for direkte login på VE-noderne. Kontrollér begge adgangsveje.
