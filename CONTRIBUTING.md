# Contributing to HP MuteLED Quirk Tester

## How to Contribute

### 1. Report Hardware IDs

The most valuable contribution is hardware data. If you have an HP laptop with mute LED issues:

```bash
# Run the hardware detection script
./scripts/hardware_detection.sh > my_hardware.txt

# Run the quirk simulator
./scripts/quirk_simulator.sh >> my_hardware.txt
```

Then:
1. Open an issue or comment on [username227/MuteLED#16](https://github.com/username227/MuteLED/issues/16)
2. Include:
   - Your laptop model and HP product name
   - The `my_hardware.txt` file output
   - Whether any of the suggested `hda-verb` commands worked
   - Your kernel version

### 2. Test on New Hardware

If you own an HP laptop:
1. Run the test scripts
2. Test the recommended `hda-verb` commands
3. Report results

### 3. Improve the Scripts

Potential enhancements:
- Support for other manufacturers (Dell, Lenovo, etc.)
- Better PCI device detection
- ACPI table parsing
- Automated test suites
- Systemd service for automated detection

To contribute code:
1. Fork this repository
2. Create a feature branch (`git checkout -b feature/your-feature`)
3. Make your changes
4. Test thoroughly on your hardware
5. Submit a pull request

### 4. Documentation

Help us improve:
- README clarity
- Script usage examples
- Kernel patch submission guide
- Hardware database

## Guidelines

- **Test on real hardware** - Don't submit changes without testing
- **Document your changes** - Update README if you modify functionality
- **Follow existing style** - Use bash best practices (shellcheck compatible)
- **Be specific about hardware** - Always include model names and IDs

## Kernel Patch Submission

Once we have enough tested hardware data, the goal is to submit a kernel patch upstream.

Future patch should:
1. ✅ Use subsystem IDs for device matching (from this project's data)
2. ✅ Implement quirk functions in kernel module
3. ✅ Support ALSA/HDA Intel driver
4. ✅ Be SELinux-friendly (kernel-level, no sudo needed)
5. ✅ Reference real hardware testing from contributors

## Questions?

Open an issue on this repository or comment on [username227/MuteLED#16](https://github.com/username227/MuteLED/issues/16).
