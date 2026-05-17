#!/bin/bash

# HP MuteLED Kernel Quirk Simulator
# Emulates kernel patch logic to determine which mute LED quirk would activate
# without requiring kernel recompilation

set -euo pipefail

echo "========================================="
echo "  HP MuteLED Kernel Quirk Simulator"
echo "========================================="
echo

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Error handling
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

# Section 1: Detect Audio Device
echo "[1] Detecting Audio Device..."
echo

if ! command -v lspci &> /dev/null; then
    error_exit "lspci not found. Please install 'pciutils' package."
fi

AUDIO_PCI=$(lspci -nn | grep -i "audio\|sound" | head -1)

if [ -z "$AUDIO_PCI" ]; then
    error_exit "No audio device found. Is this system detecting audio hardware?"
fi

echo "PCI Device: $AUDIO_PCI"
echo

# Section 2: Extract Hardware IDs
echo "[2] Extracting Hardware IDs..."
echo

if [[ $AUDIO_PCI =~ \[([0-9a-f]+):([0-9a-f]+)\] ]]; then
    VENDOR_ID="${BASH_REMATCH[1]}"
    DEVICE_ID="${BASH_REMATCH[2]}"
    success "Vendor ID: 0x$VENDOR_ID"
    success "Device ID: 0x$DEVICE_ID"
else
    error_exit "Could not parse device/vendor IDs from lspci output"
fi

echo

# Section 3: Get Subsystem Information (requires sudo for some systems)
echo "[3] Detecting Subsystem Information..."
echo

SUBSYS_INFO=$(lspci -vvv 2>/dev/null | grep -A 10 "Audio device" | grep "Subsystem" | head -1)
if [ -n "$SUBSYS_INFO" ]; then
    echo "$SUBSYS_INFO"
else
    info "Subsystem info not available (may require elevated privileges)"
fi

echo

# Section 4: Detect DMI Information
echo "[4] Detecting System Model & Vendor..."
echo

if [ ! -r /sys/devices/virtual/dmi/id/product_name ]; then
    error_exit "Cannot read DMI information. Check permissions or run with sudo."
fi

MODEL=$(tr -d '\0' </sys/devices/virtual/dmi/id/product_name | tr -d '\n')
VENDOR=$(tr -d '\0' </sys/devices/virtual/dmi/id/sys_vendor | tr -d '\n')

if [ -z "$MODEL" ]; then
    error_exit "Could not detect laptop model from DMI data"
fi

success "Vendor: $VENDOR"
success "Model: $MODEL"

echo

# Section 5: Quirk Matching
echo "[5] Matching Against Known Quirks..."
echo "========================================="
echo

# Define quirk mappings based on existing MuteLED workarounds
declare -A QUIRKS=(
    ["16-e0"]="HP Victus 16-e0xxx (SET1 Quirk)"
    ["16-xd0"]="HP Omen 16-xd0020AX (SET1 Quirk)"
    ["15s-eq1"]="HP 15s-eq1xxx (SET2 Quirk)"
    ["15s-gy0"]="HP 15s-gy0501au (SET2 Quirk)"
    ["340S G7"]="HP 340S G7 Notebook (SET2 Quirk)"
    ["15-dw4"]="HP 15-dw4xxx (SET2 Quirk)"
)

MATCHED_QUIRK=""
QUIRK_TYPE=""

for pattern in "${!QUIRKS[@]}"; do
    if echo "$MODEL" | grep -iq "$pattern"; then
        MATCHED_QUIRK="${QUIRKS[$pattern]}"
        if echo "$MATCHED_QUIRK" | grep -q "SET1"; then
            QUIRK_TYPE="set1"
        elif echo "$MATCHED_QUIRK" | grep -q "SET2"; then
            QUIRK_TYPE="set2"
        fi
        break
    fi
done

if [ -n "$MATCHED_QUIRK" ]; then
    success "QUIRK MATCHED: $MATCHED_QUIRK"
    success "Quirk Type: $QUIRK_TYPE"
else
    echo -e "${YELLOW}[!]${NC} No specific quirk matched - would use FALLBACK quirk"
    QUIRK_TYPE="fallback"
fi

echo

# Section 6: Suggested Commands to Test
echo "[6] Suggested HDA Verb Commands for Testing..."
echo "========================================="
echo

# Find audio card number
CARD=$(grep "Speaker Playback Volume" /proc/asound/card*/codec* 2>/dev/null | head -1)

if [ -z "$CARD" ]; then
    info "Could not auto-detect audio card. Assuming hwC0D0."
    HWCARD="hwC0D0"
else
    if [[ $CARD = *card0* ]]; then
        HWCARD="hwC0D0"
    elif [[ $CARD = *card1* ]]; then
        HWCARD="hwC1D0"
    elif [[ $CARD = *card2* ]]; then
        HWCARD="hwC2D0"
    else
        info "Could not determine card from codec info. Assuming hwC0D0."
        HWCARD="hwC0D0"
    fi
fi

echo "Audio Card Detected: $HWCARD"
echo

echo "To verify this quirk works, run the following commands:"
echo

case "$QUIRK_TYPE" in
    set1)
        echo "Test MUTE LED ON:"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x500 0x0b"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x400 0x8"
        echo
        echo "Test MUTE LED OFF:"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x500 0x0b"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x400 0x0"
        ;;
    set2)
        echo "Test MUTE LED ON:"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x500 0x7"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x400 0x1"
        echo
        echo "Test MUTE LED OFF:"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x500 0x7"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x400 0x0"
        ;;
    fallback)
        echo "Test MUTE LED ON:"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x500 0x0B"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x400 0x7778"
        echo
        echo "Test MUTE LED OFF:"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x500 0x0B"
        echo "  sudo hda-verb /dev/snd/$HWCARD 0x20 0x400 0x7774"
        ;;
esac

echo
echo "========================================="
echo "If these commands work, your device is a candidate for this kernel quirk!"
echo "Please report results to: https://github.com/username227/MuteLED/issues/16"
echo "========================================="
