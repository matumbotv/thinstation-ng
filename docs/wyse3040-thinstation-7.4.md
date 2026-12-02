# ThinStation NG 7.4 für Dell Wyse 3040 — Build-Anleitung

Dieses Dokument beschreibt den Bau, Test und Betrieb zweier ThinStation-7.4-Profile
für den Dell Wyse 3040 (x86_64):

- **`wyse3040-minimal`** — schlankes Basis-Image (Ethernet + WLAN, FreeRDP/RDP)
- **`wyse3040-extended`** — Komfort-Image (zusätzlich Browser, ThinLinc, SPICE)

Repository: `https://github.com/matumbotv/thinstation-ng`
Branch: `feature/wyse3040-thinstation-7.4` (basierend auf `7.4-Stable`, Commit `ece07bc`)

---

## 1. Zweck und Grenzen der beiden Profile

### `wyse3040-minimal`

| Eigenschaft | Wert |
|---|---|
| Zweck | Schlanke Thin-Client-Basis für RDP-Verbindungen |
| Netzwerk | Ethernet (DHCP) + WLAN (DHCP, WPA/WPA2) |
| Remote-Clients | FreeRDP/RDP |
| Browser | nein |
| ThinLinc | nein |
| Moonlight | nein |
| SPICE/virt-viewer | nein |
| Fenster-Manager | xfwm4 |
| Zielgröße | möglichst gering (Image, RAM, Speicher) |
| Dauerhafte lokale Daten | nein |
| Secrets im Image | nein |

### `wyse3040-extended`

| Eigenschaft | Wert |
|---|---|
| Zweck | Komfort-Image für RDP, ThinLinc, Proxmox-SPICE und Web-Zugriff |
| Netzwerk | Ethernet + WLAN (NetworkManager) |
| Remote-Clients | FreeRDP/RDP, ThinLinc (Cendio), SPICE/virt-viewer |
| Browser | Google Chrome (Firefox als Alternative auskommentiert) |
| ThinLinc | **ja** (benötigt eigene Cendio-Lizenz!) |
| Moonlight | **nein** (nicht im Repository, keine gepflegte Quelle gefunden) |
| SPICE/virt-viewer | ja |
| Fenster-Manager | xfwm4 + lightdm |
| Dauerhafte lokale Daten | nein |
| Secrets im Image | nein |

**Wichtige Einschränkungen:**

- **Moonlight**: Es existiert keine Moonlight-Paketdefinition im Repository und keine
  nachweislich gepflegte, rechtlich unproblematische Quelle für x86_64. Moonlight wurde
  bewusst nicht aufgenommen. Nachträgliche Integration erfordert eigene Paketentwicklung,
  Lizenzprüfung und Abhängigkeitsauflösung.
- **ThinLinc**: Kommerzielle Software von Cendio. Eine gültige Lizenz muss separat
  vorhanden sein. Das Paket ist im `extended`-Profil enthalten, funktioniert aber nur mit
  Lizenz und eigenem ThinLinc-Server.
- **Browser-Performance**: Chrome und Firefox auf dem Wyse 3040 wurden nicht physisch
  getestet. Keine Garantie für akzeptable Performance.
- **QEMU-Test ersetzt keinen physischen Wyse-Test**: USB-Boot, Secure Boot, WLAN,
  Audio, GPU-Beschleunigung und echte RDP/ThinLinc/Moonlight-Sitzungen müssen am
  echten Gerät verifiziert werden.

---

## 2. Welche Client-Pakete enthalten sind und warum

| Paket | Profil | Begründung |
|---|---|---|
| `freerdp` | minimal + extended | Hauptverbindung RDP zu Windows/Proxmox-VMs |
| `thinlinc` | extended | Cendio ThinLinc Client (eigener Server vorhanden) |
| `spice` | extended | SPICE/virt-viewer für Proxmox VM-Konsole und -Verwaltung |
| `chrome` | extended | Browser für Proxmox-Web-Interface und Web-Apps |
| `firefox` | extended (auskommentiert) | Alternative, falls Chrome nicht tragfähig |
| `networkmanager` | extended | Moderne Netzwerk-Verwaltung (Ethernet + WLAN) |
| `autonet` | minimal | Einfache DHCP-Netzwerk-Konfiguration |
| `wireless` + `wpa_supplicant` | minimal + extended | WLAN-Unterstützung für Wyse 3040 |
| `xorg7` (+ optional `xorg7-intel`/`xorg7-amdgpu`) | beide | Grafikgrundlage für X-Sitzungen |
| `xfwm4` + `terminal` (+ `thunar`, `lightdm` in extended) | beide | Leichtgewichtiger Desktop |
| `alsa` + `pipewire` | beide | Audio-Unterstützung |
| `qemu-guest-agent` | beide | Gast-Agent für Proxmox-VM (optional, im Build aktiv) |
| `open-vm-tools`, `vboxguest`, `xe-guest-utils` | beide (aus `build.conf.example` übernommen) | Gast-Tools für verschiedene Hypervisor |

---

## 3. Voraussetzungen und Ressourcen

### Build-Umgebung (Fedora erforderlich)

ThinStation NG benötigt laut Repository eine **Fedora-basierte** Host-Umgebung:

- Betriebssystem: Fedora (Empfehlung: Fedora 40+, `DIST_VER=44` ist der Default)
- RAM: mindestens 8 GB (30 GB freier Speicher empfohlen)
- Rechte: root oder sudo für `setup-chroot` / chroot
- Pakete: `dnf`, `chroot`, `git`, `sudo`

**Diese Umgebung (Ubuntu 26.04, kein QEMU, ~2,8 GiB RAM frei, ~5 GiB Disk frei) ist nicht ausreichend für einen vollständigen Build.** Der Build muss auf einem geeigneten Fedora-Host erfolgen (z. B. eine VM in der vorhandenen Proxmox VE — siehe `tools/proxmox-create-buildvm.sh`).

### Ziel-Hardware (Dell Wyse 3040)

- Architektur: x86_64
- Boot: UEFI empfohlen (USB-Boot im Firmware-Menü prüfen)
- Netzwerk: Ethernet + WLAN (beide im Image)
- RAM/eMMC: Größe unbekannt — muss vor USB-Image-Erstellung geprüft werden

---

## 4. Build-Befehle (im Repository)

### 4.1 Build-Umgebung vorbereiten (Fedora-Host)

```bash
# Abhaengigkeiten installieren
sudo dnf install -y dnf chroot git sudo

# Repository klonen (auf dem Build-Host)
git clone https://github.com/matumbotv/thinstation-ng.git
cd thinstation-ng
git checkout feature/wyse3040-thinstation-7.4
```

### 4.2 Profil auswählen und Build starten

**Minimal:**

```bash
cp -a ts/build/conf/wyse3040-minimal/* ts/build/.
./setup-chroot
cd /build
./build
```

**Extended:**

```bash
cp -a ts/build/conf/wyse3040-extended/* ts/build/.
./setup-chroot
cd /build
./build
```

### 4.3 Wichtige Hinweise zum Build

- `build.conf` ist ein Symlink auf `build.conf.example`. Das Kopieren der Profil-Dateien
  überschreibt die aktiven Build- und Laufzeitkonfigurationen.
- `setup-chroot` initialisiert die Chroot-Umgebung. Nicht als Aufräummaßnahme mit `-c`
  aufrufen (siehe Repository-Regeln in `AGENTS.md`).
- Build-Artefakte landen nach erfolgreichem Build in `/build/boot-images/` (innerhalb
  des Chroots).
- Nicht `setup-chroot -c` ausführen, solange wichtige Build-Ausgaben erhalten bleiben sollen.

---

## 5. Wo die Artefakte liegen

Nach erfolgreichem Build (innerhalb des Chroots unter `/build`):

| Pfad | Inhalt |
|---|---|
| `/build/boot-images/grub/` | GRUB-Boot-Images |
| `/build/boot-images/initrd/` | Initrd-Dateien |
| `/build/boot-images/templates/grub/` | GRUB-Templates |
| `/build/boot-images/templates/ipxe/` | iPXE-Templates |

Die genauen Dateinamen (ISO, EFI, IMG, …) hängen von der Build-Konfiguration ab und
werden am Build-Ende ausgegeben. Für jeden Build sollte eine SHA-256-Prüfsumme erstellt
werden:

```bash
sha256sum /build/boot-images/* > sha256sums.txt
```

---

## 6. CI-Artefakte (falls GitHub Actions implementiert)

Im Repository existiert derzeit **kein** GitHub Actions Workflow (nur GitLab-CI und
`.github/FUNDING.yml`).

Ein tragfähiger GitHub-Workflow benötigt einen **selbst gehosteten Runner auf Fedora**
(GitHub-gehostete Runner laufen Ubuntu und erfüllen nicht die ThinStation-Anforderungen).
Das Skript `tools/proxmox-create-buildvm.sh` erlegt eine entsprechende Fedora-VM auf
einer vorhandenen Proxmox VE, die als solcher Runner dienen kann.

Sobald ein Workflow existiert, sollte er:

- reproduzierbare Branch-/Commit-Auswahl verwenden,
- Buildfehler als Fehler behandeln,
- erwartete Dateien auf Existenz und Größe prüfen,
- für jedes Image eine SHA-256-Datei erzeugen,
- Artefakte mit begrenzter Aufbewahrung bereitstellen,
- keine Secrets in Logs ausgeben.

---

## 7. SHA-256-Prüfung

Nach dem Build (und nach jedem Download von CI-Artefakten):

```bash
sha256sum -c sha256sums.txt
```

Alle Dateien müssen mit "OK" bestätigt werden. Abweichungen bedeuten ein beschädigtes
oder manipuliertes Artefakt — nicht verwenden.

---

## 8. Proxmox-VM-Anleitung (Test)

Eine Test-VM in Proxmox VE kann mit dem Skript `tools/proxmox-create-buildvm.sh`
auf dem eigenen Proxmox-Host angelegt werden:

```bash
# Auf dem Proxmox VE Host (als root)
./tools/proxmox-create-buildvm.sh 9001 ts-build 8192 40
```

Dies erstellt eine Fedora-VM mit 8 GB RAM, 4 vCPUs, 40 GB Disk, die anschließend als
ThinStation-Build-Host oder als Test-VM für das gebaute Image genutzt werden kann.

**Wichtig:** Keine bestehende produktive VM überschreiben. Die neu angelegte VM ist
ausschließlich für Testzwecke.

---

## 9. USB-Anleitung (Wyse 3040)

Das erzeugte Image kann auf einen USB-Stick geschrieben werden, **nur wenn** das
erzeugte Format mit dem Schreibverfahren kompatibel ist (ISO vs. raw vs. hybrid). Das
muss anhand des tatsächlichen Build-Outputs und geeigneter Prüfwerkzeuge ermittelt
werden.

**Warnungen:**

- Daten auf dem ausgewählten USB-Stick werden beim Schreiben **gelöscht**.
- Den Stick anhand von Gerät **und** Größe sorgfältig auswählen, um nicht den falschen
  Datenträger zu überschreiben.
- **Es werden keinerlei Schreib- oder Flash-Befehle in diesem Repository ausgeführt.**
  Der Nutzer führt den Schreibvorgang selbst und eigenverantwortlich durch.

---

## 10. Wyse-3040-Testschritte

1. Build-Artefakt auf geeignetes Medium (ISO/USB) bringen.
2. Wyse 3040 einschalten, ins BIOS/UEFI-Menü gehen.
3. USB-Boot aktivieren (Boot-Priorität anpassen).
4. Secure Boot ggf. ausschalten (falls nicht benötigt oder nicht unterstützt).
5. Von USB booten.
6. Netzwerk-Initialisierung prüfen (Ethernet DHCP, dann WLAN).
7. FreeRDP-Sitzung starten und Verbindung zu einem lokalen RDP-Server testen.
8. Im `extended`-Profil: ThinLinc, Chrome, SPICE-Sitzungen prüfen.
9. Bildschirmauflösung, Audio, Tastatur/Maus prüfen.

**Noch nicht physisch verifiziert (kein Wyse 3040 vorhanden):**

- USB-Boot
- Secure Boot
- WLAN (trotz mitgebauter Treiber nicht am echten Gerät getestet)
- Audio
- GPU-Beschleunigung
- Echte RDP-, ThinLinc-, Moonlight-Sitzungen

---

## 11. Fehlerbehebung und bekannte Einschränkungen

| Problem | mögliche Ursache | Abhilfe |
|---|---|---|
| Build schlägt fehl | Keine Fedora-Umgebung, fehlende Rechte, unzureichender RAM/Disk | Auf Fedora-Host mit >=8 GB RAM und >=30 GB Disk ausführen |
| Kein Netzwerk am Wyse | Falsche Treiber, WLAN-ESSID/Key nicht gesetzt | Machine-Module anpassen, `thinstation.conf.buildtime` prüfen |
| Kein Bildschirm | Falscher Grafiktreiber | `xorg7-intel` oder `xorg7-amdgpu` aktivieren, `xorg7-qxl` für VM-Test |
| ThinLinc startet nicht | Keine Lizenz, kein Server konfiguriert | Lizenz prüfen, `SESSION_1_THINLINC_SERVER` setzen |
| Chrome startet nicht | Zu wenig RAM, fehlende Abhängigkeiten | `extended`-Profil prüfen, auf Firefox ausweichen |

**Rückweg auf unveränderten Stand:** Da nur neue Dateien unter `ts/build/conf/`,
`tools/` und `docs/` hinzugefügt wurden, kann der Branch einfach gelöscht oder
zurückgesetzt werden. Bestehende Profile unter `7.4-Stable` bleiben unberührt.

---

## 12. Nicht eingecheckte Konfigurationswerte und Secret-Verwaltung

Folgende Werte **müssen vor dem Produktivbetrieb ersetzt werden** und dürfen **nicht**
ins Repository committen:

| Wert | Wo | Hinweis |
|---|---|---|
| `SESSION_0_FREERDP_SERVER` | `thinstation.conf.buildtime` | RDP-Server-IP/Hostname (Platzhalter: `192.0.2.1`) |
| `SESSION_0_FREERDP_USER` | `thinstation.conf.buildtime` | RDP-Benutzername (Platzhalter: `tsuser`) |
| `SESSION_1_THINLINC_SERVER` | `thinstation.conf.buildtime` (extended) | ThinLinc-Server-IP/Hostname |
| `SESSION_1_THINLINC_USER` | `thinstation.conf.buildtime` (extended) | ThinLinc-Benutzername |
| `WIRELESS_ESSID` / `WIRELESS_WPAKEY` | `thinstation.conf.buildtime` | WLAN-SSID und -Schlüssel |

**Secret-Verwaltung:** Keine Passwörter, Tokens, WLAN-Schlüssel oder privaten Schlüssel
ins Image oder Git schreiben. Passwortabfragen werden über `PASS_ENABLE=true` beim Boot
interaktiv erfolgen. Für CI/Secrets ausschließlich geschützte GitHub Secrets oder eine
vergleichbare Secret-Verwaltung verwenden.

---

## 13. Versions- und Commit-Nachweis

- Repository: `https://github.com/matumbotv/thinstation-ng`
- Basis-Branch: `7.4-Stable`
- Basis-Commit: `ece07bc` (Merge pull request #131 from lkarlslund/fix/ntpconf-iburst)
- Feature-Branch: `feature/wyse3040-thinstation-7.4`
- Erstellte Dateien:
  - `ts/build/conf/wyse3040-minimal/build.conf.example`
  - `ts/build/conf/wyse3040-minimal/thinstation.conf.buildtime`
  - `ts/build/conf/wyse3040-extended/build.conf.example`
  - `ts/build/conf/wyse3040-extended/thinstation.conf.buildtime`
  - `tools/proxmox-create-buildvm.sh`
  - `docs/wyse3040-thinstation-7.4.md` (diese Datei)

**Testergebnisse:** Noch keine Build- oder Boot-Tests ausgeführt (Umgebung nicht
ausreichend — siehe Abschnitt 3). Datum, Commit, Runner/Umgebung und Teststatus werden
nach erfolgreichem Build auf dem Fedora-Host hier ergänzt.
