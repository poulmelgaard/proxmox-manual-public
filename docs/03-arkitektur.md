# 3. Overordnet arkitektur

```mermaid
flowchart TB
    ADM["Drift"]
    PDM["Datacenter Manager"]
    subgraph VE["Proxmox VE · prod-dk1"]
        P1["pve01"]
        P2["pve02"]
        P3["pve03"]
        P1 ---|"Corosync"| P2
        P2 ---|"Corosync"| P3
        P3 ---|"Corosync"| P1
    end
    PBS["Backup Server · separat fejlområde"]
    ADM --> PDM
    ADM --> VE
    PDM -->|"PVE API"| VE
    VE -->|"Gæstebackup"| PBS
    PDM -->|"PBS API · valgfrit"| PBS
```

Hver node har et særskilt bootdrev eller bootmirror. Afsæt dedikerede diske til Ceph OSD'er eller lokale ZFS-datapools. Eksemplet bruger ensartede servere og adskilte net til klyngekommunikation og tung I/O.

| Net | Eksempel | Formål |
| --- | --- | --- |
| Management | `10.10.10.0/24` | `pve01–03` bruger `.11–.13`, PDM `.30`, PBS `.40`, gateway `.1` |
| Corosync Link 0 | `10.10.20.0/24` | Fast IP `.11–.13` og lav latenstid |
| Corosync Link 1 | `10.10.21.0/24` | Fast IP `.11–.13` via en uafhængig fysisk vej |
| Ceph public | `10.10.30.0/24` | Fast IP `.11–.13`. Bærer klienttrafik og Ceph-intern trafik i eksemplet |
| Migration | `10.10.50.0/24` | Fast IP `.11–.13`. Bruges til migration og eventuelt storage-replikering |
| Gæster | Fx VLAN 110 | Samme bro, VLAN og adgang til gateway på alle HA-målnoder |

Angiv management som standardrute. Afprøv nettene mellem alle nodepar, inklusive de fysiske redundansveje. Tillad Corosync UDP 5405–5412 mellem medlemmerne og SSH TCP 22 mellem VE-noderne. VE bruger HTTPS TCP 8006, mens PBS og PDM normalt bruger TCP 8007 henholdsvis 8443. Afgræns adgang efter afsender og formål. Brug dedikeret kapacitet til Ceph, typisk mindst 10 Gbit/s som udgangspunkt, og mål I/O under genopbygning. En ekstra Ceph cluster network kan tilføjes i designet til intern trafik, hvis hardware og belastning taler for det.

Dimensionér CPU, RAM og netværk til at køre de kritiske gæster med én node ude. For Ceph med tre replikaer er den teoretiske logiske plads cirka en tredjedel af råkapaciteten før overhead og reserve. Med tre storage-noder og fejlområde `host` kan Ceph typisk fortsætte med to kopier ved ét nodeudfald, men kræver en tredje tilgængelig storage-host for at genskabe tre kopier. Ved flere noder skal reservekapacitet og CRUSH-regler stadig give plads til gendannelse efter udfald.

Se [netværk, firewall og VPN](11-netvaerk-firewall-vpn.md) for VLAN-tags, switchporte og konkrete trafikregler.

Installér i denne rækkefølge:

1. Klargør strøm, switchporte, VLAN, DNS, NTP, adresser og fysisk konsoladgang.
2. Installér samme Proxmox VE-version på alle værter, og saml klyngen.
3. Byg Ceph eller ZFS-lageret, og placér en testgæst på det.
4. Registrér klyngen i PDM og forbind backupserveren til VE.
5. Validér migration, replikering hvor relevant, HA-genstart og backupgendannelse. Tag derefter de første produktionsgæster i drift.

[Proxmox VE Administration Guide](https://pve.proxmox.com/pve-docs/pve-admin-guide.html), [Ceph-netværkskonfiguration](https://docs.ceph.com/en/tentacle/rados/configuration/network-config-ref/)
