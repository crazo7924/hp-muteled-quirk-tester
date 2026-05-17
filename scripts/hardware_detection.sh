#!/bin/bash

# HP MuteLED Hardware Detection Script
# Collects comprehensive system information for kernel quirk troubleshooting
# Output suitable for reporting to MuteLED project

set -euo pipefail

echo "========================================="
echo "  HP MuteLED Hardware Detection"
echo "========================================="
echo "$(date)"
echo

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

error_exit() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
    exit 1
}

info() {
    echo -e "${YELLOW}[INFO]${NC} $1"
}

success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

# === SYSTEM INFORMATION ===
echo "=== System Information ==="
echo

if [ -r /sys/devices/virtual/dmi/id/sys_vendor ]; then
    VENDOR=$(tr -d '\0' </sys/devices/virtual/dmi/id/sys_vendor | tr -d '\n')
    success "System Vendor: $VENDOR"
else
    info "Could not read system vendor (requires elevated permissions)"
fi

if [ -r /sys/devices/virtual/dmi/id/product_name ]; then
    MODEL=$(tr -d '\0' </sys/devices/virtual/dmi/id/product_name | tr -d '\n')
    success "Laptop Model: $MODEL"
else
    info "Could not read product name (requires elevated permissions)"
fi

if [ -r /sys/devices/virtual/dmi/id/product_version ]; then
    VERSION=$(tr -d '\0' </sys/devices/virtual/dmi/id/product_version | tr -d '\n')
    success "Product Version: $VERSION"
fi

echo
echo "System Info Output (raw):"
echo "  "
echo "  Output of 'tr -d '\\0' </sys/devices/virtual/dmi/id/product_name | tr -d '\\n':"
echo "  $MODEL"
echo

# === KERNEL INFORMATION ===
echo "=== Kernel Information ==="
echo

KERNEL=$(uname -r)
success "Kernel Version: $KERNEL"

DISTRO=$(cat /etc/os-release 2>/dev/null | grep "^PRETTY_NAME" | cut -d'=' -f2 | tr -d '"')
if [ -n "$DISTRO" ]; then
    success "Distribution: $DISTRO"
fi

echo

# === AUDIO DEVICE INFORMATION ===
echo "=== Audio Device Information ==="
echo

echo "PCI Audio Devices (lspci -nn | grep -i audio):"
echo
lspci -nn | grep -i "audio\|sound" | while read line; do
    echo "  $line"
done

echo
echo "Detailed PCI Info (lspci -vvv for first audio device):"
echo
lspci -vvv 2>/dev/null | grep -A 20 "Audio device" | head -25 | while read line; do
    echo "  $line"
done

echo

# === SUBSYSTEM IDs (For Kernel Patches) ===
echo "=== Subsystem IDs (Critical for Kernel Patches) ==="
echo

echo "Scanning /sys/bus/pci/devices for audio device subsystem IDs:"
echo

FOUND_AUDIO=false
for device in /sys/bus/pci/devices/*/; do
    if [ -f "${device}class" ]; then
        CLASS=$(cat "${device}class" 2>/dev/null)
        if [[ $CLASS =~ ^0x04 ]]; then
            FOUND_AUDIO=true
            DEVICE_NAME=$(basename "$device")
            echo "  Device: $DEVICE_NAME"
            
            if [ -f "${device}vendor" ]; then
                echo "    Vendor ID: $(cat ${device}vendor)"
            fi
            
            if [ -f "${device}device" ]; then
                echo "    Device ID: $(cat ${device}device)"
            fi
            
            if [ -f "${device}subsystem_vendor" ]; then
                SUBSYS_V=$(cat ${device}subsystem_vendor)
                echo "    Subsystem Vendor ID: $SUBSYS_V"
            fi
            
            if [ -f "${device}subsystem_device" ]; then
                SUBSYS_D=$(cat ${device}subsystem_device)
                echo "    Subsystem Device ID: $SUBSYS_D"
            fi
            
            if [ -f "${device}modalias" ]; then
                echo "    Modalias: $(cat ${device}modalias)"
            fi
            
            echo
        fi
    fi
done

if [ "$FOUND_AUDIO" = false ]; then
    info "No audio devices found in /sys/bus/pci/devices"
fi

echo

# === ALSA INFORMATION ===
echo "=== ALSA Audio Information ==="
echo

if command -v aplay &> /dev/null; then
    echo "ALSA Devices (aplay -l):"
    echo
    aplay -l 2>/dev/null | while read line; do
        echo "  $line"
    done
else
    info "aplay not found. Install 'alsa-utils' for more info."
fi

echo

echo "Audio Card Codec Info:"
echo
if [ -d /proc/asound ]; then
    grep "Speaker Playback Volume" /proc/asound/card*/codec* 2>/dev/null || echo "  (No codec info found)"
else
    info "/proc/asound not available"
fi

echo

# === MUTE LED STATUS ===
echo "=== Current Mute Status ==="
echo

if command -v pamixer &> /dev/null; then
    MUTE_STATUS=$(pamixer --get-mute)
    success "Mute Status (pamixer): $MUTE_STATUS"
else
    info "pamixer not found. Cannot check mute status."
fi

echo

# === HDA VERB TESTING CAPABILITY ===
echo "=== HDA-Verb Testing Tools ==="
echo

if command -v hda-verb &> /dev/null; then
    success "hda-verb is installed"
else
    echo -e "${RED}[!]${NC} hda-verb not found. Install 'alsa-tools' to test mute LED commands."
fi

echo

# === SUMMARY ===
echo "========================================="
echo "To share this information with the MuteLED project:"
echo
echo "1. Copy the output above:"
echo "   ./scripts/hardware_detection.sh | tee my_hardware_$(date +%Y%m%d).txt"
echo
echo "2. Share the file in:"
echo "   https://github.com/username227/MuteLED/issues/16"
echo
echo "3. Also run the quirk simulator:"
echo "   ./scripts/quirk_simulator.sh"
echo
echo "========================================="
