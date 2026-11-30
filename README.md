# ZCU216-PYNQ

ZCU216 board port targeting **PYNQ 4.0.0**, Ubuntu 24.04 / Python 3.12, and **AMD 2025.2 EDF**. PetaLinux is not used by the current build.

**Status: rc4 (v4.0.0-zcu216.1-rc4) is the current release and passed hardware validation on a ZCU216 RevA with CLK104 and XM650 (2026-11-30): fresh-card boot, EEPROM MAC before networking, self-test 9 of 9, warm and cold boots, and an RF evaluation overlay with all 8 converter tiles up, DAC 9.85 GS/s / ADC 2.5 GS/s and ADC + DAC multi-tile sync passing.** See [rc4 board results](docs/validation.md#rc4-board-results-2026-11-30), the earlier [rc1 board results](docs/validation.md#board-results-2026-11-29) and the [rc1 findings](#board-findings-rc1), all fixed in rc2–rc4. The old deployed PYNQ 3.0.1 beamforming installation and its recovered clock files remain documented under [runtime/beamforming](runtime/beamforming/README.md).

## Current port

- PYNQ submodule pinned to v4.0.0, commit `d90670c69f7b71ea1a5d23aaa3e0ec713ff5fa9f`.
- Custom EDF machine generated from a fresh Vivado 2025.2 PS-only XSA and the official ZCU216 RevA board preset/SDT.
- Stock **4 GiB PS DDR**, with the high DDR bank limited to the actual remaining 2 GiB.
- CLK104 I2C-to-SPI bridge, kernel driver and clock-table delivery through version-independent package paths.
- Standard PYNQ 4 RFSoC libraries and non-RF image self-tests.

This is a **bring-your-own-application-overlay** image port. The historical 2023.2.2 base overlay is not silently installed as 2025.2 hardware. Its bit/HWH/XSA bytes are preserved under [legacy/overlays/base](legacy/overlays/base), with hashes in [docs/legacy-artifacts.json](docs/legacy-artifacts.json). MTS wrapper/API migration and RF performance require separate validation; old binary overlays and patches are not assumed compatible with PYNQ 4.

## Image download

The [rc4 release](https://github.com/Seguar/ZCU216-PYNQ/releases/tag/v4.0.0-zcu216.1-rc4) contains the compressed image, `SHA256SUMS`, validation results and package inventory. Verify the download, extract the raw image, and verify its checksum before writing a 16 GB or larger SD card. Verify a readback of the exact raw image length listed in the release manifest. rc4 passed hardware validation; see the [rc4 board results](docs/validation.md#rc4-board-results-2026-11-30).

The [rc1 image](https://github.com/Seguar/ZCU216-PYNQ/releases/tag/v4.0.0-zcu216.1-rc1) booted on a ZCU216 RevA from a 16 GB card. Its measured boot times and hardware results are in the [rc1 validation record](docs/validation.md#board-results-2026-11-29).

## Build

Use an x86-64 Linux build machine, Docker, compatible Vivado/Vitis **2025.2** installations with ZU49DR support, and at least 100 GB free disk (more is useful). AMD tools/licenses must be obtained separately.

```sh
git clone --recurse-submodules https://github.com/Seguar/ZCU216-PYNQ.git
cd ZCU216-PYNQ
./scripts/prepare.sh
export XILINX_TOOLS=/tools/Xilinx/2025.2
export XILINXD_LICENSE_FILE="$HOME/.Xilinx"
./scripts/build.sh hardware
./scripts/build.sh sdt
```

For a complete image, put the official PYNQ 4.0.0 AArch64 rootfs and source distribution in `PYNQ/sdbuild/prebuilt`, named `pynq_rootfs.aarch64.tar.gz` and `pynq_sdist.tar.gz`. Obtain them from [pynq.io](https://www.pynq.io/) or rebuild using upstream instructions. Record their checksums for the build.

```sh
./scripts/build.sh boot   # EDF boot components, kernel, DT and zocl
./scripts/build.sh image  # complete SD image
```

Default output: `PYNQ/sdbuild/output/ZCU216-4.0.0.img`. See [build details](docs/build.md), [pinned inputs](docs/build-inputs.json) and [validation](docs/validation.md). A release is marked as such only after its exact image has passed fresh-card boot and the board tests; rc4 is the first.

## Board findings (rc1)

Measured on one ZCU216 RevA with CLK104 and XM650 fitted, booted from SD on 2026-11-29. The rc2 image includes fixes for the Ethernet MAC, shell environment, hardware clock utility, firewall backend and PAM configuration.

| Finding | Workaround on rc1 |
|---|---|
| eth0 gets a random MAC on every boot. U-Boot prints `using random MAC address` because the board EEPROM MAC is not read, so a DHCP address can change after a reboot. | Find the board through the serial console (FT4232 port B, 115200 8N1; it logs in automatically) or the DHCP server after each reboot. The static alias 192.168.2.99/24 on eth0 is always present. |
| `BOARD` is exported only for login shells, by `/etc/profile.d/boardname.sh`. `import xrfclk` then fails with `KeyError: 'BOARD'` in plain SSH commands and under `sudo`, and the `rfsoc_stack` self-test fails for the same reason. Jupyter is not affected. | Use `bash -l`, or set `BOARD=ZCU216` before running RF scripts. |
| `hwclock` is not installed (on Ubuntu 24.04 it lives in `util-linux-extra`). | After NTP sync the kernel keeps the PS RTC set by itself. |
| If the network blocks public NTP, the clock stays at the image build time and the RTC starts at 1970. | Add a drop-in such as `/etc/systemd/timesyncd.conf.d/50-local-ntp.conf` with `[Time]` and `NTP=<your NTP servers>`, then `sudo systemctl restart systemd-timesyncd`, and check `timedatectl`. |
| The kernel has no nf_tables support (`CONFIG_IP_NF_IPTABLES=y` only), while Ubuntu 24.04 defaults `iptables` to the nft backend. Tools that install firewall rules, such as VPN clients, fail with `Could not fetch rule set generation id`. | `sudo update-alternatives --set iptables /usr/sbin/iptables-legacy` and the same for `ip6tables`, then restart the affected service. |
| zocl logs `IRQ index 8 not found` and `Failed to initialize the cma mem reserved nodes`. | Under review. The XRT device opens and 512 MiB of CMA is free. It will be checked again with the first overlay and buffer allocation. |
| U-Boot reports `No Valid Environment` and SATA link timeouts. The kernel misses `regulatory.db` and `rsmu8A34xxx.bin`, and PAM misses `pam_lastlog.so`. | Harmless. U-Boot runs from its built-in environment; do not `saveenv`. |

## Existing beamforming deployment

[Runtime snapshot](runtime/beamforming/README.md) records the inspected PYNQ 3.0.1 installation, recovered LMK/LMX tables, application repository, and Vivado 2023.2.2 boundary. Those recovered tables remain byte-preserved and separate from image defaults. Nothing in this source update programs RF clocks, installs a live board, flashes an SD card, or proves MTS/calibration compatibility.

The historical PetaLinux recipe, old host setup script and patches are under [legacy](legacy/README.md). Do not mix them into the EDF build.

## References

- [PYNQ v4.0.0 release](https://github.com/Xilinx/PYNQ/releases/tag/v4.0.0)
- [PYNQ 4 external-board build system](https://github.com/Xilinx/PYNQ/blob/v4.0.0/sdbuild/BUILD_SYSTEM.md)
- [RFSoC-PYNQ](https://github.com/Xilinx/RFSoC-PYNQ/tree/v4.0.0)
- [AMD ZCU216 PS DDR specification](https://docs.amd.com/r/en-US/ug1390-zcu216-eval-bd/PS-DDR4-SODIMM-Socket)
