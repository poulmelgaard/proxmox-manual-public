# 11. Netværk, firewall og VPN

Eksemplet udbygger adresseplanen i [arkitekturen](03-arkitektur.md). VPN afsluttes på en separat router eller firewall, så en administrator stadig kan forbinde sig, hvis VE-klyngen er ude.

| VLAN | Formål | Subnet | Eksempel på pve01 |
| --- | --- | --- | --- |
| 10 | Management | `10.10.10.0/24` | `10.10.10.11`, gateway `10.10.10.1` |
| 20 | Corosync Link 0 | `10.10.20.0/24` | `10.10.20.11` |
| 21 | Corosync Link 1 | `10.10.21.0/24` | `10.10.21.11`, separat fysisk vej |
| 30 | Ceph public | `10.10.30.0/24` | `10.10.30.11`, internt selv om Ceph kalder det public |
| 50 | Migration og ZFS-replikering | `10.10.50.0/24` | `10.10.50.11` |
| 110 | VM'er | `10.10.110.0/24` | VM 101 bruger fx `10.10.110.101`, gæstegateway `10.10.110.1` |

Brug tilsvarende `.12` og `.13` til `pve02` og `pve03`. Routeren har interfaces i management- og VM-nettene. Corosync, Ceph og migration kan køre direkte mellem noderne på hvert sit VLAN uden routerinterface. Placér Link 0 og Link 1 på forskellige NIC'er og switches, hvis de skal kunne overleve en switchfejl. VLAN-tags alene giver logisk separation. Afsæt også fysisk kapacitet til Ceph og migration, så tung trafik ikke kan sulte Corosync.

## Eksempel på Proxmox-interfaces

På `pve01` viser udsnittet to separate access-porte til Corosync, et trunk til Ceph og migration og et andet trunk til management og VM'er. Erstat NIC-navnene med de faktiske. Behold øvrig konfiguration i `/etc/network/interfaces`, fx loopback og eventuelle include-linjer.

```text
iface eno1 inet manual
iface eno4 inet manual

auto vmbr1
iface vmbr1 inet manual
    bridge-ports eno1
    bridge-stp off
    bridge-fd 0
    bridge-vlan-aware yes
    bridge-vids 10 110

auto vmbr1.10
iface vmbr1.10 inet static
    address 10.10.10.11/24
    gateway 10.10.10.1

auto eno2
iface eno2 inet static
    address 10.10.20.11/24

auto eno3
iface eno3 inet static
    address 10.10.21.11/24

auto eno4.30
iface eno4.30 inet static
    address 10.10.30.11/24

auto eno4.50
iface eno4.50 inet static
    address 10.10.50.11/24
```

På switchen tillades tagget VLAN 10 og 110 mod `eno1`, tagget VLAN 30 og 50 mod `eno4`, og access-VLAN 20 og 21 mod henholdsvis `eno2` og `eno3`. Vælg `vmbr1` og **VLAN Tag 110** på VM'ens netkort. Gæsten bruger almindeligt utagget Ethernet. Sørg for, at alle HA-målnoder har samme gæstebro og VLAN. Anvend fra fysisk konsol på én node ad gangen, og kontrollér management, quorum og lager før næste node. På en eksisterende klynge skal ændring af Corosync-adresser følge [Proxmox' klyngevejledning](https://pve.proxmox.com/pve-docs/pvecm.1.html).

[Proxmox VE Network Configuration](https://github.com/proxmox/pve-docs/blob/master/pve-network.adoc)

## Firewall mellem zonerne

Brug routerens stateful firewall til trafik mellem routede zoner og Proxmox' hostfirewall til trafik ind til selve noderne. Trafik mellem to maskiner på samme VLAN passerer normalt aldrig routeren. Brug VM-firewall eller separat VLAN ved behov for isolation mellem gæster på samme segment. Tillad etablerede returforbindelser, og brug som udgangspunkt deny for øvrig indgående eller tværgående trafik. Tabellen viser startregler for dette eksempel.

| Fra | Til | Tillad |
| --- | --- | --- |
| Internet | VPN-gateway | UDP 51820 til WireGuard |
| Administrator via LAN eller VPN | VE-noder og PDM | TCP 8006 til VE og TCP 8443 til PDM. TCP 22 kun til de værter, hvor SSH-adgang er nødvendig |
| VPN-klient | Intern DNS-resolver | UDP og TCP 53 |
| PDM | VE-endpoints og eventuelt PBS | TCP 8006 til VE og TCP 8007 til PBS |
| VE-noder | PBS | TCP 8007 |
| VE-noder på hver Corosync-vej | Andre VE-noder på samme vej | UDP 5405–5412 |
| VE-noder | Andre VE-noder på relevante interne adresser | TCP 22 til klyngearbejde, sikker migration og replikering. Tillad TCP 60000–60050 på migrationsnettet, hvis den valgte migrationstype anvender direkte dataforbindelser |
| Ceph-klienter og -noder på VLAN 30 | Ceph på VLAN 30 | TCP 3300 og 6789 til MON. TCP 6800–7568 til Ceph-daemoner som upstream-udgangspunkt, afstemt med den effektive bind-konfiguration |
| VM-net | Management, Corosync og Ceph | Afvis som udgangspunkt. Tillad kun specifikke afhængigheder |
| VE og PDM | Godkendte netværkstjenester | DNS, NTP og udgående HTTPS efter behov til fx opdateringer, ACME og identitetsudbyder |

VE's automatiske firewallregler kan afhænge af den valgte backend og konfiguration. Gennemgå de effektive regler, herunder browserkonsol og clusterinterne forbindelser. Tilføj managementregler før aktivering af en restriktiv hostpolitik. Kontrollér både IPv4 og eventuelt IPv6, og hold en konsol åben, mens du tester genforbindelse. Anvend samme tilladelser på begge Corosync-veje.

[Proxmox VE Firewall](https://github.com/proxmox/pve-docs/blob/master/pve-firewall.adoc), [Ceph Tentacle Network Configuration Reference](https://docs.ceph.com/en/tentacle/rados/configuration/network-config-ref/)

## Fjernadgang med WireGuard

1. Aktivér WireGuard på routeren eller firewallen med tunnelnet `10.10.250.0/24` og gatewayens tunneladresse `10.10.250.1`. Tillad UDP 51820 til VPN-gatewayen fra WAN. Hvis en separat router står bag en offentlig NAT, videresendes kun VPN-porten. Ved CGNAT kræves et offentligt nåbart VPN-endpoint eller en VPN-løsning med relæ.
2. Opret et nøglepar pr. administratorenhed. På gatewayen angives enhedens offentlige nøgle og fx `AllowedIPs = 10.10.250.10/32`. Brug én unik tunnel-IP pr. enhed, og fjern peerens nøgle ved tab af enheden.
3. På klienten sættes egen adresse til `10.10.250.10/32`, gatewayens offentlige nøgle som peer og `Endpoint = vpn.example.net:51820`. Brug fx `AllowedIPs = 10.10.10.0/24` til split-tunnel, og konfigurér intern DNS, fx `10.10.10.53`. Navnet `vpn.example.net` skal kunne slås op, før tunnelen er oppe.
4. Tillad forwarding fra VPN-zonen til de konkrete managementmål og DNS, som klienten skal bruge. Gatewayen skal have ruter til de private mål, og målene skal kunne svare tilbage til `10.10.250.0/24`. Hvis VPN-gatewayen også er managementnettets standardgateway, har den allerede den direkte returvej. På en separat VPN-router kan der kræves en statisk returrute.
5. Test fra mobilnet eller et eksternt net. Kontrollér handshake, intern DNS og login med MFA via VE's og PDM's FQDN. Test også, at klienten ikke kan nå Ceph og Corosync. Kun VPN-porten skal være offentligt tilgængelig. WireGuard bruger enhedsnøgler, og MFA håndhæves fortsat ved login til Proxmox.

[WireGuard Quick Start](https://www.wireguard.com/quickstart/), [TLS og split-DNS](09-tls-cloudflare.md), [MFA i Proxmox](10-identitet-og-mfa.md)
