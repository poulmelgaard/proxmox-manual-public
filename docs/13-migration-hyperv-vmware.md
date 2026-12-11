# 13. Migrér fra Hyper-V og VMware til Proxmox VE

Start med en pilot for hver OS-type, og mål afbrydelsen fra sidste skrivning på kilden til første fungerende transaktion på målet. Brug resultatet til at planlægge migrationsbølger efter applikationernes afhængigheder.

| Kilde | Metode | Kontrollér først |
| --- | --- | --- |
| VMware med adgang til ESXi | Proxmox ESXi Import Wizard | ESXi-endpoint, kilde-datastore og snapshots |
| VMware uden direkte ESXi-adgang | OVF/OVA-eksport og import fra staging | OVF-definition og alle tilhørende VMDK-filer |
| Hyper-V | Eksport af slukket VM og import af VHD/VHDX | VM-generation, checkpoint-kæde og bootdriver |
| Database, domænecontroller eller gæsteklynge | Overvej applikationsbackup og restore, replikering eller genopbygning | Understøttet procedure, datakonsistens og rollback |

## Forberedelse og pilot

1. Registrér OS, CPU, RAM, firmwaretype, bootorden, disksæt, IP, VLAN, MAC og applikationsafhængigheder. Kortlæg VMware-portgrupper eller Hyper-V-switches til VE-broer og VLAN, fx `vmbr1` med VLAN 110. Afklar licenser, passthrough, RDM, delte diske og kryptering særskilt.
2. Tag en app-konsistent backup og test gendannelse. Kontrollér plads til snapshot-konsolidering på kilden og plads på staging og mållager. Begræns adgang til staging, da diskfilerne indeholder gæstens data.
3. Ved Secure Boot og vTPM dokumenteres krav og gendannelsesprocedure. Sørg for adgang til BitLocker-gendannelsesnøgler før flytning. Et nyt vTPM overtager ikke automatisk kildens tilstand. Aftal eventuel midlertidig suspension og efterfølgende genaktivering med systemejeren.
4. Afprøv første boot på et isoleret net. Kør aldrig kilde og klon med samme identitet på produktionsnettet samtidig. Mål kopiering, boot, applikationstest og tid til rollback.

## VMware ESXi og vCenter

1. Find den aktuelle ESXi-vært, VM'ens datastores og portgrupper i vCenter. Tilføj værten via **Datacenter → Storage → Add → ESXi** i VE. Kontrollér værtscertifikatet, og brug en identitet med de nødvendige læserettigheder. Gennemgå snapshots og konsolidér efter backup, hvis nødvendigt.
2. Stop applikationen og sluk gæsten på kilden. Find VM'en på ESXi-storage i VE, vælg **Import**, og kontrollér VM-ID, diskplacering, firmware og netkort. Brug fx `vm-rbd` til Ceph eller `local-zfs-ha` til ZFS. Hold netkortet afkoblet eller isoleret ved første boot.
3. Brug færdig offline-import som standard. Ved en afprøvet **Live Import** kan målet starte under kopieringen. Hold kilden slukket, og regn med afhængighed af kildelager og netværk, indtil importjobbet er færdigt.
4. Ved filbaseret import eksporteres OVF eller OVA via VMware. Udpak eventuel OVA på staging, og behold OVF og alle VMDK-filer samlet. Importér fx med `qm importovf 220 /mnt/staging/vmware-pilot/pilot.ovf vm-rbd`, hvor 220 er et ledigt VM-ID. Gennemgå den resulterende hardwarekonfiguration før start.

[Proxmox VE Migration Guide](https://pve.proxmox.com/wiki/Migrate_to_Proxmox_VE), [Proxmox qm-kommandoer](https://pve.proxmox.com/pve-docs/qm.1.html)

## Microsoft Hyper-V

1. Registrér generation og rækkefølge af system- og datadiske. Gennemgå checkpoints. Brug Hyper-V til eventuel oprydning, og vent på en færdig merge. Kopiér aldrig blot en base-VHDX, hvis den aktive gæst skriver til en AVHDX. Kontrollér, at den eksporterede disk er selvstændig.
2. Stop applikationen, sluk VM'en rent, og vælg **Export** i Hyper-V Manager. Alternativt fra PowerShell:

   ```powershell
   Export-VM -Name 'hyperv-pilot' -Path 'D:\Migration'
   ```

3. Kopiér alle VHD- eller VHDX-filer sikkert til staging på VE-siden, og kontrollér SHA-256 før og efter overførsel. Opret VM 221 med passende CPU og RAM. Brug **SeaBIOS** til Generation 1 og **OVMF** med en EFI-disk til Generation 2. Genskab Secure Boot efter gæstens krav.
4. Importér hver disk til den oprettede gæst. Eksempel med Ceph RBD:

   ```bash
   qemu-img info --backing-chain /mnt/staging/hyperv-pilot/system.vhdx
   qm disk import 221 /mnt/staging/hyperv-pilot/system.vhdx vm-rbd
   qm config 221
   ```

5. Tilslut de importerede **Unused Disk**-volumener under **Hardware**, og sæt bootordenen i **Options**. Start med en diskcontroller, gæstens OS kan boote fra, fx SATA på en kompatibel Windows-gæst, eller installér VirtIO-driveren før skift til VirtIO SCSI. Tilføj netkortet på et isoleret net til første boot.

[Microsoft Hyper-V-eksport](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/deploy/export-and-import-virtual-machines), [Hyper-V-checkpoints](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/checkpoints), [Hyper-V-generationer](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/plan/should-i-create-a-generation-1-or-2-virtual-machine-in-hyper-v)

## Første boot og accept

- **Windows:** Kontrollér boot og diskorden, og installér relevante VirtIO-drivere og QEMU Guest Agent. Kontrollér statisk IP på den nye adapter, Windows-aktivering, BitLocker og applikationslicenser. Fjern VMware Tools i målgæsten, når den nye hardware fungerer.
- **Linux:** Kontrollér bootloader, initramfs med VirtIO-understøttelse, diskreferencer i `fstab` og eventuelt ændrede interfacenavne. Tilpas gæstens netkonfiguration og installér QEMU Guest Agent efter behov.
- **Applikation:** Test adgang fra klientnettet, afhængigheder, performance og en læse- og skrivetransaktion. Registrér tjenestens faktiske RTO og eventuelle manglende data.
- **VE-drift:** Kør backup og test gendannelse. Kontrollér Ceph-sundhed og diskplacering, eller afvent første vellykkede ZFS-replikering til alle tiltænkte HA-mål. Aktivér derefter HA og gennemfør en driftsprøve efter [HA-kapitlet](08-ha-og-drift.md).

## Cutover og rollback

Aftal afbrudsvindue, beslutningstidspunkt, ansvarlig og acceptkriterier før start. Sæt evt. DNS-TTL ned i god tid. Stop indgående skrivninger, udfør sidste konsistente eksport eller synkronisering, og hold kilden slukket. Flyt VLAN, IP, DNS eller load balancer til målet efter første boot. Åbn først for almindelige produktionsskrivninger efter validering.

Hvis testen fejler før produktionsskrivninger på målet, afbryd mål-VM'en, før du tænder kilden og tilbagefører trafik. Hvis målet har modtaget produktionsskrivninger, skal applikationsejeren først beslutte, hvordan de synkroniseres tilbage eller gendannes. Behold kilden slukket i den aftalte tilbageholdelsesperiode og afvikl den efter godkendelse af data, backup og driftsansvar.
