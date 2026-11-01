"""Helper script to extract project version from pyproject.toml."""

import pathlib
import re

try:
    text = pathlib.Path("pyproject.toml").read_text(encoding="utf-8")
    m = re.search(r'version\s*=\s*"([^"]+)"', text)
    print(m.group(1) if m else "0.1.0")
except Exception:
    print("0.1.0")
