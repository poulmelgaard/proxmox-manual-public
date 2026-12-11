# 5. Installér Ceph Tentacle

Brug denne vej sammen med en fungerende VE-klynge. Afsæt ensartet OSD-kapacitet pr. storage-node og giv Ceph direkte diskadgang, typisk via HBA/JBOD. OSD-oprettelsen overtager de valgte diske.

1. Åbn **pve01 → Ceph**, og brug installationsguiden til at installere **Tentacle 20.2** fra den valgte repository-kanal. Installér samme Ceph-udgave på `pve02` og `pve03`. Initialisér klyngen én gang med public network `10.10.30.0/24`. Eksemplet bruger dette net til al Ceph-trafik.
2. Opret eller kontrollér én **Monitor** pr. node og mindst to **Managers** på forskellige noder. Kontrollér, om guiden allerede oprettede en monitor og manager på første node. Med tre MON'er kræver Ceph MON-quorum to.
3. På hver node, brug **Ceph → OSD → Create: OSD** og vælg en dedikeret, tom disk. Kontrollér serienummer, eksempelvis med `lsblk -d -o NAME,SIZE,MODEL,SERIAL`. Gentag for de afsatte diske på alle noder. Vælg antal OSD'er ud fra kapacitets-, ydelses- og fejlkrav.
4. Under **Ceph → Pools**, opret den replikerede pool `vm-rbd`. Brug `size=3`, `min_size=2` og en CRUSH-regel med fejlområde `host`. Brug PG-autoskalering. Tilføj poolen som VE-storage via guidens **Add as Storage** eller via **Datacenter → Storage → Add → RBD**. Aktivér diskindhold til de gæstetyper, der skal anvende lageret, og kontrollér tilgængelighed på alle HA-målnoder.
5. Opret en test-VM med systemdisken og eventuelle EFI- og TPM-volumener på `vm-rbd`. Fjern lokal installations-ISO efter installation. Kontrollér, at gæsten kan migreres og startes på de planlagte noder.

```bash
ceph -s
ceph osd tree
ceph osd pool get vm-rbd size
ceph osd pool get vm-rbd min_size
ceph osd pool get vm-rbd crush_rule
ceph osd crush rule dump
ceph df
pvesm status
```

Forvent tre MON'er i quorum, OSD'er `up/in` fordelt på tre hosts og efter initialisering `HEALTH_OK` med PG'er `active+clean`. Ved et enkelt nodeudfald kan den viste konfiguration fortsætte med to kopier, hvis de øvrige komponenter er sunde. Afslut recovery og tjek kapacitet før næste vedligeholdelsesindgreb. En sænkning af `min_size` ændrer databeskyttelsen og hører ikke til den normale failovertest.

[Proxmox VE 9.3 og Ceph-versioner](https://www.proxmox.com/en/about/company-details/press-releases/proxmox-virtual-environment-9-3), [Proxmox pveceph](https://pve.proxmox.com/pve-docs/pveceph.1.html), [Ceph-pools](https://docs.ceph.com/en/tentacle/rados/operations/pools/)
