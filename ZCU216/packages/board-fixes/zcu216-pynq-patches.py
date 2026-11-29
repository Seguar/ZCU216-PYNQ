#!/usr/bin/env python3
"""Apply small, checked patches to the installed PYNQ 4.0.0 files.

1. pynq/pl.py PLMeta.dict_views: upstream sets `_dict_views_cached` before
   loading `_current_metadata.pkl`; if the load fails it deletes the file and
   returns without setting `_dict_view_cache`, so the next access raises
   AttributeError. clear_pl_statefile.service (PL.reset() at boot) then fails
   after any boot that follows an overlay load (measured on the ZCU216, rc3).
2. selftest python/jupyter.py: Jupyter needs about 60 s after boot on the
   ZCU216; wait up to 120 s before reporting it inactive.

Each patch is applied once; an unexpected file content is an error.
"""
import glob
import sys
from pathlib import Path


def patch(path, old, new, marker):
    p = Path(path)
    s = p.read_text()
    if marker in s:
        print(f"already patched: {p}")
        return
    if s.count(old) != 1:
        sys.exit(f"unexpected content in {p}; patch not applied")
    p.write_text(s.replace(old, new))
    print(f"patched: {p}")


pl = glob.glob("/usr/local/share/pynq-venv/lib/python3*/site-packages/pynq/pl.py")
if len(pl) != 1:
    sys.exit(f"expected one pynq/pl.py, found {pl}")
patch(pl[0],
      'if hasattr(cls, "_dict_views_cached"):\n            return cls._dict_view_cache\n',
      'if hasattr(cls, "_dict_views_cached"):\n            # ZCU216 patch: the cache may be unset after a failed load\n            return getattr(cls, "_dict_view_cache", None)\n',
      "ZCU216 patch: the cache may be unset")

patch("/usr/local/share/pynq-selftest/tests/python/jupyter.py",
      'def run(p=None):\n    rc, _ = sh("systemctl is-active --quiet jupyter.service")\n',
      'def run(p=None):\n    # ZCU216 patch: Jupyter starts about 60 s after boot; wait up to 120 s\n    sh("for i in $(seq 1 120); do systemctl is-active --quiet jupyter.service && ss -tln | grep -q :9090 && break; sleep 1; done")\n    rc, _ = sh("systemctl is-active --quiet jupyter.service")\n',
      "ZCU216 patch: Jupyter starts")
