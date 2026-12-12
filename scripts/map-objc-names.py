#!/usr/bin/env python3
"""Fix up code that the rename scripts leave pointing at upstream names.

Run after rename-namespace.sh and rename-pbm-prefix.sh, once the fork's own
changes are re-applied. It does three things:

1. Swift: remaining references to the `Prebid` class as a type
   (`: Prebid`, `-> Prebid`, `extension Prebid`, `Prebid()`, `Prebid.shared`)
   become `SellwildPrebid`.
2. Objective-C: `Prebid *`, `Prebid.shared` and `[Prebid ...]` become
   `SellwildPrebid`.
3. Objective-C: every Swift type exposed as `@objc(SWPB<Name>) ... <Name>`
   is referred to by its prefixed runtime name in .m/.h files.

String literals are left alone. Usage: python3 scripts/map-objc-names.py
"""
import pathlib
import re
import subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
files = subprocess.run(
    ["git", "ls-files", "SellwildPrebid", "EventHandlers", "SellwildPrebidTests"],
    cwd=ROOT, capture_output=True, text=True, check=True,
).stdout.split()

swift_type = re.compile(r'(:\s*|->\s*|extension\s+|=\s*)Prebid(?=\s*[,!?{)=]|\s*$|\(\))', re.M)
swift_call = re.compile(r'(?<![A-Za-z_.])Prebid(?=\(\)|\.shared\b)')
objc_prebid = re.compile(r'(?<![A-Za-z0-9_"+/])Prebid(?=\s*\*|\.shared|\])')
objc_decl = re.compile(
    r'@objc\((\w+)\)\s*(?:@\w+(?:\([^)]*\))?\s*)*'
    r'(?:public\s+|open\s+|final\s+|internal\s+|@objcMembers\s+)*'
    r'(?:class|enum|protocol)\s+(\w+)'
)

names = {}
for f in files:
    if f.endswith(".swift") and not f.startswith("SellwildPrebidTests"):
        for runtime, swift in objc_decl.findall((ROOT / f).read_text()):
            if runtime != swift:
                names[swift] = runtime

changed = 0
for f in files:
    path = ROOT / f
    if f.endswith(".swift"):
        lines = path.read_text().split("\n")
        out = [l if '"' in l else swift_call.sub("SellwildPrebid", swift_type.sub(r"\1SellwildPrebid", l)) for l in lines]
        text = "\n".join(out)
    elif f.endswith((".m", ".h")):
        text = path.read_text(errors="surrogateescape")
        text = objc_prebid.sub("SellwildPrebid", text).replace("[Prebid ", "[SellwildPrebid ")
        for swift, runtime in names.items():
            text = re.sub(r'(?<![A-Za-z0-9_"])' + re.escape(swift) + r'(?![A-Za-z0-9_"])', runtime, text)
    else:
        continue
    if text != path.read_text(errors="surrogateescape"):
        path.write_text(text, errors="surrogateescape")
        changed += 1
print(f"{len(names)} @objc names mapped, {changed} files changed")
