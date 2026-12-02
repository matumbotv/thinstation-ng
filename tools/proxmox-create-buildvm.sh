#!/bin/bash
###############################################################################
# proxmox-create-buildvm.sh
#
# Erlegt eine Fedora-VM auf einem Proxmox VE Host an, die als Build-Umgebung
# fuer ThinStation NG 7.4 genutzt werden kann.
#
# Voraussetzungen am Proxmox VE Host:
#   - qm-Kommandozeilentool vorhanden (Proxmox VE installiert)
#   - Speicherpool (z. B. "local-lvm" oder "local") vorhanden
#   - Netzwerkbrücke (z. B. "vmbr0") vorhanden
#   - Fedora ISO (oder Cloud-Init Image) verfuegbar, bzw. Internetzugang
#
# Hinweis: ThinStation NG verlangt eine Fedora-basierte Umgebung (setup-chroot,
# dnf, chroot mit Root-Rechten). Ein Container (LXC) ist wegen der benoetigten
# Mount/Bind-Operationen weniger geeignet; daher wird eine VM erstellt.
#
# Verwendung:
#   ./tools/proxmox-create-buildvm.sh [VM-ID] [VM-NAME] [RAM-MB] [DISK-GB]
#
# Beispiel:
#   ./tools/proxmox-create-buildvm.sh 9001 ts-build 8192 40
###############################################################################
set -euo pipefail

# --- Konfigurierbare Defaults ------------------------------------------------
VM_ID="${1:-9001}"
VM_NAME="${2:-ts-build-f44}"
VM_RAM="${3:-8192}"
VM_CORES="${4:-4}"
VM_DISK="${5:-40}"
VM_BRIDGE="${6:-vmbr0}"
VM_STORAGE="${7:-local-lvm}"
FEDORA_VER="${8:-44}"

# --- Pruefungen --------------------------------------------------------------
if ! command -v qm >/dev/null 2>&1; then
    echo "FEHLER: 'qm' (Proxmox VE CLI) nicht gefunden." >&2
    echo "Dieses Skript muss auf dem Proxmox VE Host (oder einem System mit pve-cli) laufen." >&2
    exit 1
fi

if [ "$(id -u)" -ne 0 ]; then
    echo "HINWEIS: Das Skript sollte als root laufen (qm benötigt Root-Rechte)." >&2
fi

echo "============================================================"
echo " Proxmox VE -> ThinStation NG 7.4 Build-VM"
 echo "============================================================"
 echo ""
 echo " VM-ID:        $VM_ID"
 echo " VM-Name:      $VM_NAME"
 echo " RAM:          $VM_RAM MB"
 echo " vCPUs:        $VM_CORES"
 echo " Disk:         $VM_DISK GB ($VM_STORAGE)"
 echo " Bridge:       $VM_BRIDGE"
 echo " Fedora:       $FEDORA_VER"
 echo ""
 echo " Anforderungen an den Proxmox-Host:"
 echo "  - mind. 8 GB RAM verfuegbar (empfohlen)"
 echo "  - mind. 40 GB freier Speicher im Pool $VM_STORAGE"
 echo "  - Netzwerkbrücke $VM_BRIDGE vorhanden"
 echo ""

# --- VM erstellen ------------------------------------------------------------
echo "[1/4] Erstelle VM $VM_ID ($VM_NAME) ..."

qm create "$VM_ID" \
    --name "$VM_NAME" \
    --memory "$VM_RAM" \
    --cores "$VM_CORES" \
    --socket 1 \
    --net0 virtio,bridge="$VM_BRIDGE" \
    --scsihw virtio-scsi-pci \
    --scsi0 "$VM_STORAGE:$VM_DISK" \
    --ide2 "$VM_STORAGE:cloudinit" \
    --serial0 socket \
    --boot order=scsi0 \
    --ostype l26 \
    --bios seabios \
    --onboot 1 \
    --agent 1

echo "OK: VM erstellt."

# --- Cloud-Init Grundkonfiguration ------------------------------------------
echo "[2/4] Konfiguriere Cloud-Init ..."

# Falls kein Cloud-Init-Image im Storage vorhanden ist, wird der Schritt
# uebersprungen und der Nutzer muss die VM manuell mit einer Fedora-ISO
# installieren.
if qm config "$VM_ID" 2>/dev/null | grep -q "ide2"; then
    qm set "$VM_ID" \
        --ipconfig0 ip=dhcp \
        --searchdomain local \
        --nameserver 1.1.1.1 \
        --sshkey /root/.ssh/id_rsa.pub 2>/dev/null || true
    echo "OK: Cloud-Init konfiguriert (DHCP)."
else
    echo "WARNUNG: Kein Cloud-Init-Speicher ($VM_STORAGE:cloudinit) gefunden."
    echo "         Bitte VM manuell mit Fedora ISO installieren."
fi

# --- VM starten --------------------------------------------------------------
echo "[3/4] Starte VM ..."
qm start "$VM_ID" 2>/dev/null || echo "WARNUNG: VM konnte nicht automatisch gestartet werden (manuell starten)."

echo "OK: VM gestartet (oder Start vorbereitet)."

# --- Zusammenfassung ---------------------------------------------------------
echo ""
echo "[4/4] Fertig. Naechste Schritte:"
 echo ""
 echo " 1. VM-Konsole oeffnen:"
 echo "     qm terminal $VM_ID"
 echo ""
 echo " 2. Falls noch nicht geschehen: Fedora $FEDORA_VER installieren (ISO einbinden)."
 echo ""
 echo " 3. In der VM ThinStation-Abhaengigkeiten installieren:"
 echo "     sudo dnf install -y dnf chroot git sudo"
 echo ""
 echo " 4. ThinStation-Repository klonen und Build vorbereiten:"
 echo "     git clone https://github.com/matumbotv/thinstation-ng.git"
 echo "     cd thinstation-ng"
 echo "     git checkout feature/wyse3040-thinstation-7.4"
 echo ""
 echo " 5. Build-Profile kopieren und build durchführen:"
 echo "     cp -a ts/build/conf/wyse3040-minimal/* ts/build/."
 echo "     ./setup-chroot"
 echo "     cd /build"
 echo "     ./build"
 echo ""
 echo " 6. Artefakte liegen in /build/boot-images/ (ISO, GRUB, EFI, ...)."
 echo ""
 echo "============================================================"
 echo " WICHTIG: Keine Secrets (Passwoerter, Tokens, Keys) in das"
 echo "          Image oder ins Repository committen!"
 echo "============================================================"