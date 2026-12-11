# 8. HA, backup og accepttest

## Aktivér HA på en pilotgæst

Kontrollér, at VM 101 kører, har adgang til sine data og sit net på alle tilladte målnoder, og at der er tilstrækkelig CPU og RAM med én node ude. Kontrollér HA-services og watchdog-opsætningen. Brug hardware-watchdog hvor understøttet, og validér adfærden på den faktiske servermodel.

I **Datacenter → HA → Rules** oprettes den relevante node-affinitetsregel, hvis gæsten kun må køre på bestemte noder. For ZFS skal reglen være streng og afspejle replikeringstopologien. Under **Datacenter → HA → Resources** tilføjes VM 101 med ønsket tilstand **started**. Alternativ kommando til registreringen:

```bash
ha-manager add vm:101 --state started
ha-manager status
```

For en HA-administreret gæst kan der anmodes om planlagt flytning til en egnet node med `ha-manager migrate vm:101 pve02`. Kontrollér udfaldet i opgaveloggen og via applikationen. Gennemgå eventuelle lokale enheder, CPU-kompatibilitet og storage-regler ved fejl.

## Konfigurér PBS

Installér PBS på separat infrastruktur, opret et datastore, og opret en dedikeret identitet med de nødvendige datastorerettigheder. I VE bruges **Datacenter → Storage → Add → Proxmox Backup Server** med server, datastore, bruger eller token og det verificerede certifikatfingeraftryk ved behov. Under **Datacenter → Backup** oprettes et job for piloten. Aftal backupinterval, retention, verificering og kopi uden for sitet efter tjenestens krav. Bekræft succes i både VE og PBS.

Gendan en backup med nyt VM-ID på et isoleret net. Start gæsten og test applikation og data. Dokumentér desuden, hvordan nodeopsætning, DNS, VLAN, certifikater og PDM-konfiguration kan genskabes. Gæstebackup og gendannelse af managementmiljøet er to forskellige opgaver.

## Accepttest

Brug en pilotgæst og et aftalt testvindue. Gennemfør én fejl ad gangen og genskab fuld sundhed mellem prøver. Notér tidspunkt for fejl, HA-hændelser, første succesfulde applikationssvar og seneste læsbare testtransaktion.

| Prøve | Handling | Accept |
| --- | --- | --- |
| Planlagt vedligehold | Migrér pilot-VM'en til en anden node | Tjenesten holder sig inden for det aftalte afbrudsvindue |
| Corosync-redundans | Afbryd kun aktiv Link 0, mens Link 1 er sund | Klyngen har quorum, og gæsten fortsætter |
| Uventet nodefejl | Sluk pilotens aktive node via out-of-band management | Overlevende noder har quorum. Gæsten genstarter én gang på et tilladt mål, og applikationen kommer op inden for aftalt RTO. Ved Ceph virker I/O på de tilgængelige replikaer. Ved ZFS kan data læses fra seneste kopi inden for aftalt RPO |
| Lager efter node-retur | Start noden igen og følg Ceph recovery eller ZFS-job | Ceph når `active+clean`, eller ZFS-job kører igen til de forventede mål |
| PDM utilgængelig | Stop PDM midlertidigt | VE kan administreres direkte, og eksisterende HA-status er sund |
| Gendannelse | Gendan PBS-backup som en separat VM | Applikationen og valgte testdata er læsbare, og gendannelsestiden er målt |

Ved drift overvåges quorum, HA-status, Ceph-sundhed og fri plads, ZFS-poolstatus, replikeringens seneste succes samt PBS-verifikation. Udpeg ejere af alarmerne. Ved opdatering arbejdes én node ad gangen med planlagt gæsteflytning og en sundhedscheck mellem noder. Brug `pvecm status`, `ha-manager status`, `ceph health detail`, `zpool status` og `pvesr status` efter behov. Ved siden af den normale failoverprocedure bør et tab af quorum eller flere storage-noder have sin egen genopretningsplan.

[Proxmox HA Manager](https://pve.proxmox.com/pve-docs/ha-manager.1.html), [Proxmox Backup Server-dokumentation](https://pbs.proxmox.com/docs/), [Backup i Proxmox VE](https://pve.proxmox.com/pve-docs/vzdump.1.html)
