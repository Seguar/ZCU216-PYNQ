# Validation status

Checked 2026-11-16 against PYNQ v4.0.0 and AMD 2025.2. The image passed offline checks, booted on a ZCU216 RevA on 2026-11-29 ([rc1 board results](#board-results-2026-11-29)), and release rc4 passed hardware validation on 2026-11-30 ([rc4 board results](#rc4-board-results-2026-11-30)).

## Test / how

Generated the PS-only XSA with real Vivado 2025.2 and the official ZCU216 preset; ran both hardware and SDT wrapper modes inside the upstream PYNQ 4 Docker environment. Generated SDT with `zcu216-reva`, preprocessed and compiled it together with the EDF board additions, and inspected the resulting nodes. Ran the pinned PYNQ Makefile boot target in dry-run mode and hardware-free integrity checks.

## Results

All of those checks passed. The compiled DT reports ZCU216 RevA, stock 2 GiB low + 2 GiB high PS memory, 33333333 Hz PS reference clock, CLK104 bridge/clock nodes and 512 MiB CMA constrained to low memory. The new self-test IDs exist in the pinned upstream package. Historical binary bytes match the old commit; recovered clock files and their manifest remain unchanged.

SDTGen reports a fallback warning for `CONFIG.PSU__PSS_REF_CLK__FREQMHZ`; the resulting reference frequency was independently checked in the compiled DT. No firmware execution is inferred from that check. PS-only hardware export does not implement a PL design or establish RF timing.

## Conclusion / remaining work

All EDF boot/kernel/zocl/kernel-devsrc builds and complete image assembly passed. The exact assembled image passed partition bounds, FAT/ext4 integrity, boot-file comparisons, final DTB, root identity, installed dependency commit and SSH service/socket ordering checks. PYNQ 4.0.0 and RFSoC libraries imported under ARM user-mode QEMU; NumPy sum(arange(1024)) returned 523776. Seven hardware-free source/cleanup tests passed. The final Linux map exposes 4095 MiB of the stock 4 GiB.

Fresh-card boot, the PYNQ self-test, Jupyter, CMA allocation, overlay loading, CLK104 programming, all 16 DACs and 16 ADCs, and ADC/DAC MTS have since passed on the board (rc4 results below). RF performance figures (levels, sweeps, drift) are measured on the XM650 loopback and published on the [ZCU216 bring-up page](https://seguar.github.io/zcu216-bringup/); they describe that loopback setup, not a datasheet guarantee. The release holds the image, exact hashes, package inventory, kernel configuration and resolved EDF revisions.

No running board or RFSoC configuration was changed. See `validation.json` for the machine-readable status.

## rc4 board results (2026-11-30)

**Test.** Fresh-card boot of the exact rc4 image on the same ZCU216 RevA (CLK104 and XM650 fitted), the PYNQ checks, the rc4 PL-state fix, a warm reboot, and one load of an RF evaluation overlay (all 16 DACs and 16 ADCs, CLK104 SSMP clock route).

**How.** The raw image was written to the board's 16 GB microSD as a whole device: 8,188,329,984 bytes at 21.6 MB/s, read back at 99.1 MB/s. The SHA-256 of the read-back equals the release value `a93b1b06…53e9`. The board booted from SD and was checked over SSH. The overlay was loaded after a reboot with the PL empty. The bitstream and HWH SHA-256 were checked first.

**Results (measured).**

- Boot: kernel 4.2 s and userspace 71.9 s on the first boot (root partition resize and SSH host-key generation). Board commit `5aa96a3`, PynqLinux 4.0.0. The root partition grew to 15 GB.
- Network: `zcu216-eeprom-mac` finished at 10.47 s, before `ifup@eth0` at 10.51 s. eth0 carries the board's EEPROM MAC (Xilinx OUI), the default route is present, and systemd reports 0 failed units.
- Self-test: 9 of 9. After a warm reboot it passed 9 of 9 at 1 min uptime; on rc3 it needed about 95 s.
- PL-state fix: the installed `pynq/pl.py` has the `getattr(cls, "_dict_view_cache", None)` fallback. With a corrupt `_current_metadata.pkl`, two `PL.dict_views` reads returned `None` without `AttributeError`, and the clear script exited 0. `clear_pl_statefile.service` succeeded on every boot, including after an overlay load.
- Warm reboot: MAC ordering, default route, NTP and the self-test all repeated.
- RF overlay (one cold load):
  - all 8 converter tiles reached state 15;
  - DAC PLLs at 9.850 GS/s, ADC at 2.500 GS/s;
  - CLK104 locked;
  - both PL DDR4 banks calibrated;
  - ADC multi-tile sync status 0, latency 64 on all four tiles;
  - DAC multi-tile sync status 0, latency 336 on all four tiles.

The cold power-off RTC test and the RF loopback measurements (16-channel XM650 map, levels, 3–6.5 GHz sweep, drift) were run on rc3, whose image differs from rc4 only in the two PYNQ patches. Results are on the [ZCU216 bring-up page](https://seguar.github.io/zcu216-bringup/).

**Conclusions.** rc4 passes every check rc3 passed and fixes the rc3 `clear_pl_statefile` failure. It is promoted from pre-release to release. Remaining work is RF characterisation (relative phase, a full overnight drift run, other loopback cards), not image faults.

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
