#!/usr/bin/env bash
# SPDX-License-Identifier: BSD-3-Clause
# Fixes for findings from the first rc1 boot on a ZCU216 RevA (2026-11-29).
set -euo pipefail
target=${1:?Offline target root required}
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
sudo install -m 0755 "$here/zcu216-eeprom-mac" "$target/usr/local/sbin/zcu216-eeprom-mac"
sudo install -m 0644 "$here/zcu216-eeprom-mac.service" "$target/etc/systemd/system/zcu216-eeprom-mac.service"
sudo install -m 0755 "$here/zcu216-pynq-patches.py" "$target/usr/local/sbin/zcu216-pynq-patches.py"
