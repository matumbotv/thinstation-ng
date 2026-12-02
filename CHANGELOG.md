# Changelog — ThinStation NG 7.4 (Fork: matumbotv/thinstation-ng)

## [unreleased] — ThinStation 7.4 für Dell Wyse 3040

### Hinzugefügt

- Neues Build-Profil `wyse3040-minimal` unter `ts/build/conf/wyse3040-minimal/`:
  - Schlankes Basis-Image für Dell Wyse 3040 (x86_64)
  - Ethernet + WLAN (DHCP, WPA/WPA2) via `autonet`, `wireless`, `wpa_supplicant`
  - FreeRDP/RDP als Hauptverbindung
  - Xorg 7, xfwm4, ALSA/PipeWire, Liberation/Noto Fonts
  - Kein Browser, kein ThinLinc, kein Moonlight, keine dauerhaften lokalen Daten

- Neues Build-Profil `wyse3040-extended` unter `ts/build/conf/wyse3040-extended/`:
  - Baut auf `wyse3040-minimal` auf
  - Zusätzlich: Google Chrome, ThinLinc Client (Cendio, eigene Lizenz erforderlich),
    SPICE/virt-viewer, NetworkManager, SSH, sudo, nano, thunar, lightdm, ntpd

- Dokumentation unter `docs/wyse3040-thinstation-7.4.md`:
  - Zweck und Grenzen beider Profile
  - Paketbegründung, Voraussetzungen, Ressourcen
  - Exakte Build-Befehle, Artefakt-Pfade, SHA-256-Prüfung
  - Proxmox-VM-Anleitung, USB-Hinweise, Wyse-3040-Testschritte
  - Fehlerbehebung, bekannte Einschränkungen, Rückweg

- Skript `tools/proxmox-create-buildvm.sh`:
  - Legt auf einem vorhandenen Proxmox VE Host eine Fedora-Build-VM an
  - 8 GB RAM, 4 vCPUs, 40 GB Disk, Cloud-Init (falls verfügbar)
  - Dokumentierte nächste Schritte für ThinStation-Build

### Nicht aufgenommen (beabsichtigt oder geprüft)

- Moonlight: keine Paketdefinition im Repository, keine nachweislich gepflegte
  Quelle für x86_64 gefunden, rechtlich/technisch unklar. Nicht integriert.
- ThinLinc: kommerziell (Cendio), erfordert eigene Lizenz. Nur im `extended`-Profil.

### Bekannte Einschränkungen

- Kein Build- oder Boot-Test in dieser Umgebungsausführung möglich (Host ist Ubuntu
  26.04, kein Fedora, kein QEMU, unzureichender RAM/Disk). Build muss auf einem
  Fedora-Host erfolgen (z. B. Proxmox VE VM via `tools/proxmox-create-buildvm.sh`).
- Physische Wyse-3040-Tests (USB-Boot, Secure Boot, WLAN, Audio, GPU, echte
  RDP/ThinLinc-Sitzungen) stehen noch aus.

### Basis

- Upstream-Branch: `7.4-Stable`
- Upstream-Commit: `ece07bc` (Merge pull request #131 from lkarlslund/fix/ntpconf-iburst)
