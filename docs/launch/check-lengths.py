"""Check store listing fields in listing-copy.md against store character limits.

Run: python3 docs/launch/check-lengths.py
"""

import re
import sys
from pathlib import Path

LIMITS = {
    "App name / Title (30)": 30,
    "App Store subtitle (30)": 30,
    "Play short description (80)": 80,
    "App Store promotional text (170)": 170,
}

text = Path(__file__).with_name("listing-copy.md").read_text(encoding="utf-8")
failed = False
for label, limit in LIMITS.items():
    for value in re.findall(r"\*\*" + re.escape(label) + r":\*\* (.+)", text):
        status = "ok" if len(value) <= limit else "TOO LONG"
        failed |= len(value) > limit
        print(f"{status:8} {len(value):4}/{limit:<4} {label}: {value}")

for kw in re.findall(r"keywords \(100[^`]*`([^`]+)`", text, re.S):
    status = "ok" if len(kw) <= 100 else "TOO LONG"
    failed |= len(kw) > 100
    print(f"{status:8} {len(kw):4}/100  keywords: {kw}")

for block in re.findall(r"\*\*Description \(4000\):\*\*\n\n((?:>.*\n)+)", text):
    body = "\n".join(line.lstrip("> ").rstrip() for line in block.splitlines())
    status = "ok" if len(body) <= 4000 else "TOO LONG"
    failed |= len(body) > 4000
    print(f"{status:8} {len(body):4}/4000 description")

sys.exit(1 if failed else 0)
