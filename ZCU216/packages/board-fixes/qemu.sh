#!/usr/bin/env bash
# SPDX-License-Identifier: BSD-3-Clause
set -euo pipefail
# 1. Real Ethernet MAC: U-Boot does not parse the ZCU216 EEPROM format and
#    falls back to a random MAC, so set eth0 from the EEPROM before networking.
systemctl enable zcu216-eeprom-mac.service
# 2. BOARD for non-login shells and sudo (pam_env reads /etc/environment);
#    without it `import xrfclk` raises KeyError: 'BOARD' and rfsoc_stack fails.
grep -q '^BOARD=' /etc/environment || echo 'BOARD=ZCU216' >> /etc/environment
# 3. hwclock lives in util-linux-extra on Ubuntu 24.04. iptables is installed
#    with the legacy backend because the kernel has no nf_tables support.
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends util-linux-extra iptables
update-alternatives --set iptables /usr/sbin/iptables-legacy
update-alternatives --set ip6tables /usr/sbin/ip6tables-legacy
apt-get clean
# 4. pam_lastlog.so is absent on Ubuntu 24.04; drop the reference that logs an error.
sed -i 's/^session\s\+optional\s\+pam_lastlog\.so/# &  # module absent on Ubuntu 24.04/' /etc/pam.d/login
# 5. Patches to installed PYNQ files (PL dict_views cache, selftest Jupyter wait).
python3 /usr/local/sbin/zcu216-pynq-patches.py
