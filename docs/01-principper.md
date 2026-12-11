# 1. Principper

**Klyngen.** Proxmox VE bruger Corosync til medlemskab og quorum. Klyngefilsystemet `pmxcfs` deler konfigurationen under `/etc/pve`, herunder gæstedefinitioner. Gæsternes diske ligger på den storage, der er valgt til hver gæst.

**Quorum.** Ved én stemme pr. node og uden ekstra stemmer kræves et flertal. En klynge med tre noder kræver to stemmer, fire noder kræver tre, og fem noder kræver tre. Et netværksbrud kan derfor være lige så afgørende som en ødelagt server. Beregn Proxmox-quorum, Ceph MON-quorum og Ceph-datatilgængelighed hver for sig.

**HA og fencing.** Proxmox HA kan genstarte en registreret gæst på en anden egnet node efter en fejl. Watchdog-baseret fencing beskytter mod, at en isoleret node fortsat kører gæsten, mens en anden node overtager. En HA-genstart indebærer en afbrydelse. Ved planlagt arbejde kan en kompatibel VM ofte live-migreres, mens den kører. Test også gæster med særlige krav til CPU, netværk og enheder.

**RPO og RTO.** RPO beskriver, hvor meget data man kan miste, målt i tid. RTO beskriver, hvor hurtigt tjenesten skal være tilbage. Mål RTO ved en fungerende applikation set fra klienten. En startet VM er kun et delmål.

| Egenskab | Ceph RBD | Lokal ZFS med Proxmox-replikering |
| --- | --- | --- |
| Dataplacering | Delt bloklager med distribuerede replikaer | Lokale diske og planlagte kopier på udvalgte noder |
| Ved nodefejl | En overlevende node kan bruge samme RBD-disk, mens Ceph fortsat kan levere I/O | En overlevende node kan starte fra sin seneste vellykkede kopi |
| Datatab | Designet til at bevare kvitterede storage-skrivninger inden for det dimensionerede fejlscenarie. Gæstens og applikationens buffere kan stadig miste data | Skrivninger siden sidste vellykkede replikering til den valgte node kan gå tabt |
| Belastning | Replikering og genopbygning bruger CPU, netværk og disk på tværs af noder | Første kopiering og efterfølgende ændringer bruger disk og migrationsnet |
| Egnethed | Gæster med lav tolerance for tab af bekræftede skrivninger | Gæster med et aftalt datatabsvindue og plads til lokale kopier |

Replikaer beskytter tilgængeligheden ved bestemte fejl. Gem versionshistorik og gendannelsespunkter på et uafhængigt backupsystem, og test gendannelse. Ved tab af et helt site afhænger gendannelsen af kopier og infrastruktur uden for sitet.

[Klynge, HA, Ceph og storage-replikering i Proxmox VE Administration Guide](https://pve.proxmox.com/pve-docs/pve-admin-guide.html)
