# Validation status

Checked 2026-11-16 against PYNQ v4.0.0 and AMD 2025.2. A complete experimental image now exists and has passed offline checks. On 2026-11-29 it booted on a ZCU216 RevA; see [board results](#board-results-2026-11-29).

## Test / how

Generated the PS-only XSA with real Vivado 2025.2 and the official ZCU216 preset; ran both hardware and SDT wrapper modes inside the upstream PYNQ 4 Docker environment. Generated SDT with `zcu216-reva`, preprocessed and compiled it together with the EDF board additions, and inspected the resulting nodes. Ran the pinned PYNQ Makefile boot target in dry-run mode and hardware-free integrity checks.

## Results

All of those checks passed. The compiled DT reports ZCU216 RevA, stock 2 GiB low + 2 GiB high PS memory, 33333333 Hz PS reference clock, CLK104 bridge/clock nodes and 512 MiB CMA constrained to low memory. The new self-test IDs exist in the pinned upstream package. Historical binary bytes match the old commit; recovered clock files and their manifest remain unchanged.

SDTGen reports a fallback warning for `CONFIG.PSU__PSS_REF_CLK__FREQMHZ`; the resulting reference frequency was independently checked in the compiled DT. No firmware execution is inferred from that check. PS-only hardware export does not implement a PL design or establish RF timing.

## Conclusion / remaining work

All EDF boot/kernel/zocl/kernel-devsrc builds and complete image assembly passed. The exact assembled image passed partition bounds, FAT/ext4 integrity, boot-file comparisons, final DTB, root identity, installed dependency commit and SSH service/socket ordering checks. PYNQ 4.0.0 and RFSoC libraries imported under ARM user-mode QEMU; NumPy sum(arange(1024)) returned 523776. Seven hardware-free source/cleanup tests passed. The final Linux map exposes 4095 MiB of the stock 4 GiB.

Fresh-card boot, the PYNQ self-test and Jupyter have since passed on the board (below). Runtime allocation, overlay loading and RF/MTS operation remain **unverified**. See the experimental release for the image, exact hashes, package inventory, kernel configuration and resolved EDF revisions. Do not call this image RF-verified.

No running board or RFSoC configuration was changed. See `validation.json` for the machine-readable status.

## Board results (2026-11-29)

**Test.** First boot of the exact rc1 image on a ZCU216 RevA (XCZU49DR, 4 GiB PS DDR4) with CLK104 and XM650 fitted, then the PYNQ functional checks. No bitstream was loaded.

**How.** The raw image was written to a 16 GB microSD as a whole device. Exactly 8,268,021,760 bytes were read back, and their SHA-256 equals the release value `10b449e0…a999d`. The board was set to SD boot (SW2 = 1110), with the serial console logged read-only from power-on. After boot, read-only commands ran over the console and SSH, followed by `sudo pynq-selftest` (ZCU216 manifest, no bitstream) and a Jupyter kernel round-trip.

**Results (measured).**

| Stage | Time from FSBL banner |
|---|---|
| PMU firmware 2025.2 | 0.096 s |
| TF-A BL31 | 0.944 s |
| U-Boot 2025.01 | 1.919 s |
| Starting kernel | 10.048 s |
| Linux 6.12.40 | 11.168 s |
| Login prompt | 27.952 s |

- Identity: model `ZynqMP ZCU216 RevA`; U-Boot reports chip zu49dr, silicon v3. PynqLinux 4.0.0 (Verona) on Ubuntu 24.04. `/boot/REVISION` reads `Release 4.0.0 (Verona) 2026_11_16 d90670c`, board commit `87424ba`.
- Storage and memory: root is `/dev/mmcblk0p2` (ext4), resized to 15 GB on first boot. MemTotal is 4,017,028 kB and CMA 524,288 kB.
- System and network: systemd `running` with 0 failed units. eth0 runs at 1 Gb/s full duplex with a DHCP address.
- Self-test, 8 of 9 PASS: resize, networking, cma, jupyter, xrt (`pyxrt.device(0)` opens), image_identity, user_groups, baseconfig. **rfsoc_stack FAIL:** `import xrfclk` raises `KeyError: 'BOARD'` outside a login shell; `xrfdc` and `xsdfec` import fine.
- Jupyter: password login works, and a new kernel printed `523776 aarch64 ZCU216` for `np.arange(1024).sum(), platform.machine(), BOARD`.
- Libraries: PYNQ 4.0.0, Python 3.12.3, NumPy 1.26.4, xrfdc 1.0, xrfclk 2.0.

**Conclusions.** The image boots and runs PYNQ on the board. The open findings are listed in the [README](../README.md#board-findings-rc1): random MAC, `BOARD` in non-login shells, no `hwclock`, NTP when public servers are blocked, and the zocl CMA message. Overlay loading, CLK104 programming, RF converters and MTS are the next tests.
