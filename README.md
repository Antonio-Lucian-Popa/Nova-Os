# ✦ Nova OS

Un sistem de operare cu desktop propriu, **Nova Shell**, construit pe fundația stabilă **Ubuntu 24.04 LTS**
(compatibil cu tot ce merge pe Ubuntu). Are **uneltele Kali Linux** integrate curat și un **asistent AI local**.

## Nova Shell (desktopul)

- Bară de sus plutitoare: lansatorul ✦, spațiile de lucru, ceasul centrat și tava de sistem
- **Nova Dock**: dock în formă de pilulă din sticlă, cu zoom fluid la hover și indicator propriu: capsulă luminoasă violet→cyan și halo sub aplicația activă
- **Spotlight** pe tasta Super: caută aplicații și fișiere și face calcule, centrat pe ecran
- Schemă de culori Nova (dark, violet/cyan), iconițe Papirus, fonturi Inter + JetBrains Mono
- Ferestre fără margini, cu titlu centrat, umbre mari și blur
- Ecran de login Nova propriu, splash de pornire animat, boot splash și meniu GRUB Nova
- Terminal Konsole cu profil Nova (zsh, autosugestii, prompt ✦)

Tehnic, Nova Shell e KDE Plasma 5.27, complet redesenat prin fișierele din `overlay/` (look-and-feel `org.nova.desktop`, tema SDDM `nova`, schema de culori `Nova`).

## Ce are Nova și NU au Ubuntu / Kali

| Funcție | Ce face | Ubuntu | Kali |
|---|---|:-:|:-:|
| **Nova Arsenal** (`arsenal`) | Uneltele Kali (Metasploit, Burp, nuclei…) rulează într-un container Kali izolat. Comenzile apar direct în terminal, iar aplicațiile grafice apar în meniu. Sistemul nu se poate strica niciodată din cauza pachetelor Kali. | ✗ | ✗ |
| **Nova AI** (`ai`) | Asistent AI **offline și privat** (Ollama) care **face lucruri pe PC** când îi ceri (creează foldere, instalează programe, caută fișiere…). Comenzile riscante îți cer confirmarea. Plus `ai cmd`, `ai explain`, `ai fix` | ✗ | ✗ |
| **Nova Ghost** (`ghost on`) | Un singur buton pentru Tor + MAC aleator + proxy de sistem | ✗ | ✗ |
| **Engage** (`engage new x`) | Spații de lucru pentru pentest/CTF: scanări salvate, log de sesiune, raport generat automat | ✗ | ✗ |
| Confidențialitate implicită | MAC aleator pe Wi-Fi, IPv6 privacy, fără snap, fără telemetrie snap | ✗ | ✗ |
| Aplicații | LibreOffice, VLC, codecuri, magazin de aplicații (Discover + Flathub), imprimante | ✓ | parțial |
| Unelte native | nmap, wireshark, sqlmap, hydra, john, hashcat, aircrack-ng, ffuf, radare2… direct din Ubuntu | parțial | ✓ |
| **Nova Drivers** (`nova-drivers`) | Detectează placa video și instalează driverul NVIDIA oficial, cu module semnate de Canonical (merge cu Secure Boot, fără chei MOK). Merge și pe plăcile foarte noi, pe care Ubuntu nu le recunoaște încă (alege cel mai nou driver „open”). Instalatorul îl pune automat dacă ești online | parțial | ✗ |
| Nova Shell | Desktop propriu: bară și dock plutitoare, Spotlight, login, splash, culori și iconițe proprii | ✗ | ✗ |

## Construire ISO

Necesită doar Docker (fără sudo, nimic nu se instalează pe sistemul tău):

```bash
./build.sh
```

Rezultatul: `out/nova-0.1-amd64.iso` (+ `.sha256`, lista de pachete, log).

## Testare în mașina virtuală

**QEMU (cel mai rapid):**

```bash
qemu-system-x86_64 -enable-kvm -m 16G -smp 4 -cpu host -vga virtio -display gtk -cdrom out/nova-0.1-amd64.iso -boot d
```

**VirtualBox / VMware:** tip *Ubuntu (64-bit)*, **16 GB RAM** (minimum 8 GB), 4 CPU, 40 GB disc, Video: VMSVGA cu 128 MB memorie video și **accelerare 3D activată** (pentru blur și animații). Pentru boot UEFI, dezactivează Secure Boot.

Sesiunea live pornește automat ca utilizatorul `nova`, fără parolă.

**Persistență (recomandat):** adaugă VM-ului un al doilea disc formatat ext4 cu eticheta `writable`. Nova salvează atunci pe el tot ce instalezi (Ollama, modele AI, Kali), în loc de RAM, și le păstrează după repornire:

```bash
truncate -s 60G nova-persistence.img && mkfs.ext4 -L writable nova-persistence.img
```

Intrarea „Live, clean” din meniul de boot pornește fără modificările salvate.

## Instalare pe PC

1. Scrie ISO-ul pe un stick USB (minim 8 GB) cu **balenaEtcher**, **Rufus** (mod DD) sau `dd`.
2. Pornește PC-ul de pe stick. Merge pe BIOS și UEFI, **inclusiv cu Secure Boot activ**.
3. În sesiunea live, dublu-click pe **Instalează Nova OS** (pe desktop sau în meniu).
4. Instalatorul te întreabă: limba și fusul orar, tastatura, discul (ștergere completă, lângă Windows sau manual, cu **criptare opțională**), apoi utilizatorul și parola.

Instalatorul pune automat și driverul NVIDIA dacă ai placă NVIDIA și ești conectat la internet. Altfel, după instalare deschizi **Nova Drivers**.

După instalare, meniul de boot Nova apare 3 secunde, ca să poți alege Windows dacă ai dual-boot.

**Hardware suportat din prima:**
- **Intel / AMD:** grafică (OpenGL, Vulkan, decodare video).
- **NVIDIA:** cu nouveau, sau cu driverul oficial instalat cu `nova-drivers`.
- **Wi-Fi și Bluetooth:** prin linux-firmware.
- **Sunet pe laptopuri:** Intel SOF.
- **Imprimante:** CUPS + HPLIP.
- **Scanere.**
- **Discuri:** NTFS, exFAT, Btrfs, LUKS.

## Primii pași în Nova

```bash
ai setup                  # instalează motorul AI + un model (o singură dată)
ai cum scanez porturile deschise din rețeaua mea?
ai fă un folder proiecte pe Desktop
ai cmd găsește fișierele mai mari de 1GB
arsenal init core         # descarcă Kali + Metasploit, SecLists, NetExec...
msfconsole                # rulează direct din Kali
arsenal install web       # Burp Suite, ZAP, nuclei, subfinder...
ghost on                  # Tor + MAC aleator
engage new htb-box 10.10.10.5
engage scan 10.10.10.5
```

## Structura proiectului

```
build.sh                    punct de intrare (Docker)
build/inside.sh             debootstrap → squashfs → ISO hibrid BIOS+UEFI
build/chroot-setup.sh       instalare pachete, branding, Nova Shell
build/packages/*.list       listele de pachete
overlay/                    fișiere copiate în sistem (unelte, temă, configurări)
iso/boot/grub/grub.cfg      meniul de boot
```

## Limitări cunoscute (v0.1)

- Uneltele care au nevoie de root în Arsenal se rulează cu `arsenal sudo <cmd>` (de exemplu `arsenal sudo responder -I eth0`).
- Fără disc de persistență, în sesiunea live totul stă în RAM: zona în care se poate scrie are cam jumătate din RAM-ul VM-ului. Kali + Metasploit au nevoie de ~4–5 GB, deci dă VM-ului 16 GB RAM. Arsenal verifică spațiul înainte și te avertizează.
- `ID=nova` în `/etc/os-release` (cu `ID_LIKE=ubuntu`). Câteva scripturi terțe care verifică strict `ID=ubuntu` pot refuza să ruleze. `/etc/lsb-release` rămâne Ubuntu pentru compatibilitate.

Folosește uneltele de securitate doar pe sisteme pe care le deții sau pentru care ai permisiune scrisă.
