# 6. Klargør lokal ZFS og replikering

Eksemplet bruger lokale ZFS-mirrors på hver node og replikering af VM 101 fra `pve01` til både `pve02` og `pve03`.

1. På hver node identificeres to dedikerede diske med `lsblk -d -o NAME,SIZE,MODEL,SERIAL`. Under **Disks → ZFS → Create: ZFS** oprettes en pool med navnet `vmdata` og RAID-niveau **Mirror**. Fravælg automatisk tilføjelse som cluster-storage, så den fælles storage-definition kan oprettes én gang. Pooloprettelse overskriver valgte diske.
2. Under **Datacenter → Storage → Add → ZFS** oprettes ID `local-zfs-ha` med pool `vmdata`. Vælg relevante indholdstyper og alle tiltænkte noder. Hver node skal have sin egen pool med samme navn. Behold storage som lokal.
3. Opret VM 101 på `pve01` med alle vedvarende VM-volumener på `local-zfs-ha`, inklusive EFI- og TPM-diske, hvis de bruges. Fjern lokal installations-ISO. Gennemgå andre lokale afhængigheder før HA.
4. Vælg **VM 101 → Replication → Add**. Opret ét job til `pve02` og ét til `pve03`. Brug eksempelvis `*/15` for hvert kvarter. Migrationsnettet fra klyngeopsætningen kan bære replikeringstrafikken. Kontrollér den faktiske netvej og sæt eventuelt ratebegrænsning efter måling.
5. Afvent første vellykkede kopiering til begge noder. Kontrollér derefter, at flere efterfølgende kørsler lykkes og at begge mål har plads til vækst. Gennemfør en planlagt migration og kontrollér retning og kopi­noder efter flytningen. Proxmox kan vende et job, når en gæst migreres til en tidligere replikeringsdestination.
6. Begræns HA-placering med en streng node-affinitetsregel til noder, som kan drive gæsten og har de relevante replikaer. Gennemgå replikeringsjob efter failover og efter hver ændring i placeringen.

```bash
zpool status vmdata
zfs list -r vmdata
pvesm status
pvesr status
```

Brug **Replication**-visningen til at se seneste vellykkede kørsel og eventuelle fejl for begge mål. Et 15-minutters interval giver et planlagt kopieringstidspunkt. Det reelle tabsvindue kan være længere ved forsinkede eller fejlede jobs. Efter failover skal den aktive gæsts datalinje være afklaret, før en tilbagevendt node eller ældre kopi bruges igen.

[Proxmox Storage Replication](https://pve.proxmox.com/pve-docs/pvesr.1.html), [Proxmox storage-konfiguration](https://pve.proxmox.com/pve-docs/pvesm.1.html)
