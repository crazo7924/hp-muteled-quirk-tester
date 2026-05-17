# HP MuteLED Kernel Quirk Tester

User-space hardware detection and kernel quirk emulation framework for testing HP mute LED fixes **without kernel recompilation**.

This repository supports the development of permanent kernel patches for HP laptop mute LED functionality, as discussed in [username227/MuteLED#16](https://github.com/username227/MuteLED/issues/16).

## Overview

Testing kernel quirks (device-specific fixes) typically requires:
1. Modifying kernel source code
2. Recompiling the entire kernel
3. Installing and rebooting with the new kernel
4. Distro-specific kernel image handling

This framework sidesteps those requirements by providing:
- **User-space quirk emulation** - Replicate kernel patch logic without kernel rebuilds
- **Hardware detection** - Automatically identify audio device IDs and model information
- **PCI subsystem matching** - Test quirk matching against real hardware IDs
- **Crowdsourced hardware data** - Collect device information for robust kernel patches

## Quick Start

### Prerequisites

```bash
# Debian/Ubuntu
sudo apt install alsa-tools pamixer pciutils dmidecode

# Fedora/RHEL
sudo dnf install alsa-tools pamixer pciutils dmidecode

# Arch
sudo pacman -S alsa-tools pamixer pciutils dmidecode
```

### Basic Usage

```bash
# Clone the repository
git clone https://github.com/crazo7924/hp-muteled-quirk-tester
cd hp-muteled-quirk-tester

# Make scripts executable
chmod +x scripts/*.sh

# Run the quirk simulator
./scripts/quirk_simulator.sh

# Or, for advanced PCI detection
./scripts/pci_quirk_detector.sh

# Collect comprehensive hardware info
./scripts/hardware_detection.sh
```

## What Each Script Does

### `quirk_simulator.sh`
Emulates the kernel patch's quirk-matching logic:
- Detects audio device and model name
- Matches against known HP laptop quirks
- Recommends which HDA verb commands should be used
- Reports which kernel quirk would activate

**Output Example:**
```
=== MuteLED Kernel Quirk Simulator ===

[1] Detecting Audio Device...
Raw PCI: 00:1f.3 Intel Corporation Cannon Lake PCH cAVS

[2] Detecting Subsystem IDs...
Subsystem: Intel Corporation...

[3] Detecting DMI Information...
Vendor: HP
Model: HP Victus Laptop 16-e0xxx

[4] Quirk Matching Results:
========================================
✓ QUIRK MATCHED: HP Victus 16-e0xxx - Use set1 verb commands

[5] Suggested HDA Verb Commands to Test:
==========================================
Test these to verify mute LED on:
  sudo hda-verb /dev/snd/hwC0D0 0x20 0x500 0x0b
  sudo hda-verb /dev/snd/hwC0D0 0x20 0x400 0x8
```

### `pci_quirk_detector.sh`
Advanced detection using PCI subsystem IDs (the method kernel patches use):
- Parses `/sys/bus/pci/devices/` for real hardware IDs
- Extracts subsystem vendor and device IDs
- Matches against a quirk database
- **More reliable than DMI-based matching** (survives BIOS updates)

**Why This Matters:** Kernel patches should use subsystem IDs instead of product name strings because:
- ✅ Persistent across BIOS updates
- ✅ Hardware-level identification
- ✅ Works even if DMI strings change
- ✅ Industry standard in kernel drivers

### `hardware_detection.sh`
Comprehensive system information collector:
- Audio device details (vendor, device ID, subsystem IDs)
- DMI information (product name, vendor)
- ALSA card mapping
- All data formatted for reporting

## Testing Workflow

### For Individual Users

1. **Run the quirk simulator:**
   ```bash
   ./scripts/quirk_simulator.sh
   ```

2. **Note the recommended HDA verb commands**

3. **Test those commands manually:**
   ```bash
   # Find your audio card
   grep "Speaker Playback Volume" /proc/asound/card*/codec*
   
   # Test mute LED ON
   sudo hda-verb /dev/snd/hwC0D0 0x20 0x500 0x0b
   sudo hda-verb /dev/snd/hwC0D0 0x20 0x400 0x8
   
   # Test mute LED OFF
   sudo hda-verb /dev/snd/hwC0D0 0x20 0x500 0x0b
   sudo hda-verb /dev/snd/hwC0D0 0x20 0x400 0x0
   ```

4. **If it works:** Report results in [username227/MuteLED#16](https://github.com/username227/MuteLED/issues/16) or open a new GitHub issue

5. **If it doesn't work:** 
   - Run `hardware_detection.sh` and share the output
   - Try additional verb commands from the [MuteLED wiki](https://github.com/username227/MuteLED/wiki/Get-Support-For-Your-Laptop-Model)
   - Report findings with hardware info

### For Kernel Patch Developers

1. **Gather Hardware Data**
   ```bash
   for device in /sys/bus/pci/devices/*/; do
       if grep -q "Audio device" "$device/class" 2>/dev/null; then
           echo "Device: $device"
           cat "$device/subsystem_vendor"
           cat "$device/subsystem_device"
       fi
   done
   ```

2. **Build Quirk Database**
   - Collect subsystem ID pairs from contributors
   - Create a kernel patch mapping subsystem IDs → quirk functions
   - Use `pci_quirk_detector.sh` to validate matching

3. **Test Before Submission**
   - Use `pci_quirk_detector.sh` to verify detection logic
   - Have multiple users test with their hardware
   - Document which subsystem IDs each quirk applies to

## Hardware Database

Currently supported (based on existing MuteLED workarounds):

| Model | Subsystem ID | Quirk Type | Status |
|-------|--------------|-----------|--------|
| HP Victus 16-e0xxx | (To be documented) | set1_mute_led | ✓ Working |
| HP Omen 16-xd0 | (To be documented) | set1_mute_led | ✓ Working |
| HP 15s-eq1xxx | (To be documented) | set2_mute_led | ✓ Working |
| HP 15s-gy0501au | (To be documented) | set2_mute_led | ✓ Working |
| HP 340S G7 | (To be documented) | set2_mute_led | ✓ Working |
| HP 15-dw4xxx | (To be documented) | set2_mute_led | ✓ Working |

**Help needed:** Run `hardware_detection.sh` and report your subsystem IDs!

## Contributing

### Report Hardware IDs

If you have an HP laptop with mute LED issues:

1. **Run the detection script:**
   ```bash
   ./scripts/hardware_detection.sh | tee my_hardware.txt
   ```

2. **Open an issue** with:
   - Model name
   - Output of `hardware_detection.sh`
   - Whether the quirk simulator matched your device
   - Which HDA verb commands work (if you tested)

3. **Or comment on** [username227/MuteLED#16](https://github.com/username227/MuteLED/issues/16)

### Improve the Scripts

- Add support for non-HP devices (Dell, Lenovo, etc.)
- Enhance PCI device detection
- Add ACPI table parsing for additional quirk types
- Create automated test suites

## Kernel Patch Integration

Once this testing framework gathers enough hardware data, the next step is submitting a kernel patch to:

- **Linux kernel (upstream)**: `sound/pci/hda/` or `drivers/platform/x86/`
- **Target**: Add HP mute LED quirks to `snd-hda-intel` or `hp-wmi` driver

Patches should:
1. ✅ Use subsystem IDs for matching (from this framework's data)
2. ✅ Include hardware-specific quirk functions
3. ✅ Work without requiring userspace scripts (SELinux-friendly)
4. ✅ Be tested with real hardware from contributors

## References

- [MuteLED Repository](https://github.com/username227/MuteLED) - The original workaround script
- [Issue #16: Linux Kernel Patch Discussion](https://github.com/username227/MuteLED/issues/16) - Kernel patch proposal
- [Linux Kernel HDA Documentation](https://www.kernel.org/doc/html/latest/sound/designs/hw_constraints.html)
- [HP WMI Driver](https://github.com/torvalds/linux/blob/master/drivers/platform/x86/hp-wmi.c)

## License

GPLv3 - See LICENSE file

## Related Issues

- [MuteLED#15](https://github.com/username227/MuteLED/issues/15) - Bazzite compatibility
- [MuteLED#16](https://github.com/username227/MuteLED/issues/16) - Linux kernel patch discussion
- [MuteLED#17](https://github.com/username227/MuteLED/issues/17) - HP 15-dw1xxx support needed

## Questions?

Open an issue on this repository or comment on [MuteLED#16](https://github.com/username227/MuteLED/issues/16).
