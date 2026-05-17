#!/bin/bash

# HP MuteLED PCI Subsystem ID Quirk Detector
# Uses /sys/bus/pci/devices to detect hardware subsystem IDs
# This is the method kernel patches use for permanent, robust identification

set -euo pipefail

echo "========================================="
echo "  HP MuteLED PCI Quirk Detector"
echo "========================================="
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

echo "[1] Scanning PCI Devices for Audio Hardware..."
echo

if [ ! -d /sys/bus/pci/devices ]; then
    error_exit "/sys/bus/pci not available. This tool requires Linux sysfs."
fi

AUDIO_DEVICES=()

for device in /sys/bus/pci/devices/*/; do
    # Check if this is an audio device
    if [ -f "${device}class" ]; then
        CLASS=$(cat "${device}class")
        # Audio device class: 0x040300
        if [[ $CLASS =~ ^0x04 ]]; then
            DEVICE_NAME=$(basename "$device")
            AUDIO_DEVICES+=("$DEVICE_NAME")
        fi
    fi
done

if [ ${#AUDIO_DEVICES[@]} -eq 0 ]; then
    error_exit "No audio devices found in /sys/bus/pci/devices"
fi

echo "Found ${#AUDIO_DEVICES[@]} audio device(s):"
echo

# Process each audio device
for i in "${!AUDIO_DEVICES[@]}"; do
    DEVICE="${AUDIO_DEVICES[$i]}"
    DEVICE_PATH="/sys/bus/pci/devices/$DEVICE"
    
    echo "[$((i+1))] Device: $DEVICE"
    
    # Get vendor and device IDs
    if [ -f "${DEVICE_PATH}/vendor" ] && [ -f "${DEVICE_PATH}/device" ]; then
        VENDOR=$(cat "${DEVICE_PATH}/vendor")
        DEVID=$(cat "${DEVICE_PATH}/device")
        echo "    Vendor ID: $VENDOR"
        echo "    Device ID: $DEVID"
    fi
    
    # Get subsystem vendor and device (this is what kernel quirks use)
    if [ -f "${DEVICE_PATH}/subsystem_vendor" ] && [ -f "${DEVICE_PATH}/subsystem_device" ]; then
        SUBSYS_VENDOR=$(cat "${DEVICE_PATH}/subsystem_vendor")
        SUBSYS_DEVICE=$(cat "${DEVICE_PATH}/subsystem_device")
        echo "    Subsystem Vendor: $SUBSYS_VENDOR"
        echo "    Subsystem Device: $SUBSYS_DEVICE"
        echo "    Subsystem Pair: $(echo $SUBSYS_VENDOR | cut -c3-):$(echo $SUBSYS_DEVICE | cut -c3-)"
    fi
    
    # Get device name
    if [ -f "${DEVICE_PATH}/modalias" ]; then
        MODALIAS=$(cat "${DEVICE_PATH}/modalias")
        echo "    Modalias: $MODALIAS"
    fi
    
    echo
done

echo "[2] Checking Against Known HP Mute LED Quirks..."
echo "========================================="
echo

# Quirk database: (subsystem_vendor_id:subsystem_device_id) => quirk_info
# Note: These are examples - real IDs should be collected from contributors
declare -A KNOWN_QUIRKS=(
    # Add HP subsystem ID pairs as they're discovered
    # Format: "vendor:device"="Model Name - Quirk Type"
)

if [ ${#KNOWN_QUIRKS[@]} -eq 0 ]; then
    info "Quirk database is currently empty."
    echo "Please help by running ./hardware_detection.sh and reporting subsystem IDs!"
else
    for pair in "${!KNOWN_QUIRKS[@]}"; do
        for device in "${AUDIO_DEVICES[@]}"; do
            DEVICE_PATH="/sys/bus/pci/devices/$device"
            if [ -f "${DEVICE_PATH}/subsystem_vendor" ] && [ -f "${DEVICE_PATH}/subsystem_device" ]; then
                SUBSYS_VENDOR=$(echo $(cat "${DEVICE_PATH}/subsystem_vendor") | cut -c3-)
                SUBSYS_DEVICE=$(echo $(cat "${DEVICE_PATH}/subsystem_device") | cut -c3-)
                CURRENT_PAIR="${SUBSYS_VENDOR}:${SUBSYS_DEVICE}"
                
                if [ "$CURRENT_PAIR" = "$pair" ]; then
                    success "Quirk Match: ${KNOWN_QUIRKS[$pair]}"
                fi
            fi
        done
    done
fi

echo
echo "[3] Recommendations"
echo "========================================="
echo
echo "To help us build a robust kernel patch:"
echo
echo "1. If your device matches a known quirk, test with:"
echo "   ./scripts/quirk_simulator.sh"
echo
echo "2. Share your subsystem IDs with:"
echo "   ./scripts/hardware_detection.sh | tee my_hardware.txt"
echo
echo "3. Report to: https://github.com/username227/MuteLED/issues/16"
echo
echo "========================================="
