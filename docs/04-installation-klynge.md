# 4. Installér Proxmox VE og opret klyngen

1. Hent Proxmox VE 9.3 x86-64 ISO, kontrollér SHA-256 mod download­siden, og start installationsmediet på hver node. Brug tre tomme noder til eksemplet.
2. Vælg installationsdisk ud fra model, serienummer og størrelse. Installationen overskriver måldisken. Brug separate drev til gæstedata. Hvis boot skal bruge ZFS-mirror, vælg de to afsatte bootdrev i ISO-installeren.
3. Angiv tidszone, administratoroplysninger og fast management-IP. Brug FQDN som `pve01.example.net`, `pve02.example.net`, `pve03.example.net`. Opret eller kontrollér DNS og NTP, før noderne samles.
4. Log ind på `https://10.10.10.11:8006` og tilsvarende for de øvrige noder. Under hver nodes **Updates → Repositories** vælges den korrekte kanal. Enterprise kræver abonnement. Ved brug af no-subscription aktiveres den kanal, og det utilgængelige enterprise-repository deaktiveres. Opdatér alle værter og genstart efter behov.
5. Under hver nodes **System → Network** oprettes de planlagte forbindelser. Giv Corosync-, Ceph- og migrationsinterfaces de adresser, de skal bruge. Opret ens gæstebroer, eksempelvis `vmbr1`, på alle noder. Kontrollér switchens VLAN-konfiguration, og brug fysisk konsol ved ændringer af managementnettet.

Kontrollér hver node før join:

```bash
hostname --fqdn
getent hosts pve01.example.net pve02.example.net pve03.example.net
timedatectl
ip -br address
ip route
pveversion -v
```

Test eksempelvis Link 0 fra `pve01` til `pve02` med `ping -I 10.10.20.11 10.10.20.12`. Gentag for Link 1, Ceph og migration samt alle relevante nodepar.

På `pve01` vælges **Datacenter → Cluster → Create Cluster**. Navngiv klyngen `prod-dk1` og vælg nodeadresserne for Link 0 og Link 1. Kopiér **Join Information**. På `pve02` og derefter `pve03` vælges **Join Cluster**. Indsæt oplysningerne, kontrollér certifikatfingeraftrykket, og vælg den nye nodes egne Link 0- og Link 1-adresser. Brug en tom node ved join, som erstatter dens lokale klyngekonfiguration.

Alternativ til GUI, kørt på den anførte node:

```bash
# pve01
pvecm create prod-dk1 --link0 10.10.20.11 --link1 10.10.21.11

# pve02
pvecm add 10.10.10.11 --link0 10.10.20.12 --link1 10.10.21.12

# pve03
pvecm add 10.10.10.11 --link0 10.10.20.13 --link1 10.10.21.13
```

```bash
pvecm status
pvecm nodes
corosync-cfgtool -s
```

Forvent tre medlemmer, `Quorate: Yes` og forbindelse på begge links. Vælg migrationsnettet `10.10.50.0/24` i **Datacenter → Options → Migration Settings**. Gå videre til [Ceph](05-ceph.md) eller [ZFS](06-zfs.md).

[Proxmox-installationsmedier](https://www.proxmox.com/en/downloads/), [Klyngevejledning](https://pve.proxmox.com/pve-docs/pvecm.1.html)
