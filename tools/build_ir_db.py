#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Builds assets/data/ir_db.json from the CC0-covered part of Flipper-IRDB.

Only files added after the upstream CC0 commit are used. That commit must be
present in the local clone:

    git -C references/Flipper-IRDB fetch --depth 1 origin <CC0_COMMIT>
"""

import json
import re
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "references" / "Flipper-IRDB"
OUTPUT = ROOT / "assets" / "data" / "ir_db.json"
CC0_COMMIT = "2319685f2cbf0cd3f809609622cade14d24fb819"
MAX_OUTPUT_BYTES = 5 * 1024 * 1024
MAX_PATTERN_MICROS = 2_000_000

CATEGORIES = {
    "TVs": "tv",
    "ACs": "ac",
    "LED_Lighting": "led",
    "Fans": "fan",
    "Projectors": "projector",
    "SoundBars": "audio",
    "Audio_and_Video_Receivers": "audio",
    "Speakers": "audio",
}

NOT_A_BRAND = {"Unknown", "BrandUnknown", "Generic_Unknown_Brand", "Hotels"}

# Files whose own notes point to a source outside the CC0 contribution.
UNCLEAR_SOURCE = {
    "ACs/Lloyd/Lloyd_GLS12I3FWSBV.ir": "extracted from an Android APK",
    "Audio_and_Video_Receivers/Denon/Denon_DRA_395.ir": "generated from irdb",
    "Fans/Mitsubishi/Mitsubishi_R30J-HRV.ir": "generated from an unnamed table",
}

BRAND_NAMES = {
    "ContinentalEdison": "Continental Edison",
    "Fossi Audio": "Fosi Audio",
    "GREE": "Gree",
    "Kanto YU": "Kanto",
    "MontgomeryWard": "Montgomery Ward",
    "PolkAudio": "Polk Audio",
    "ProBreeze": "Pro Breeze",
    "Silver_Crest": "Silvercrest",
    "Sonnenkoenig": "Sonnenkönig",
    "Thonet_and_Vander": "Thonet & Vander",
    "Tween": "Tween Light",
}

# Listed even without profiles, so that the app can find them by name.
POPULAR_BRANDS = [
    "LG", "Samsung", "Vestel", "Arçelik", "Beko", "Sunny", "Onvo", "Regal",
    "Altus", "Sony", "Philips", "Panasonic", "TCL", "Hisense", "Xiaomi",
    "Daikin", "Mitsubishi", "Gree", "Midea", "Grundig", "Toshiba", "Sharp",
    "Profilo", "Bosch", "Siemens", "Telefunken", "Finlux", "Axen", "Haier",
    "Fujitsu", "Airfel", "Epson", "BenQ", "Optoma", "JBL", "Bose", "Yamaha",
]

# Protocol -> (address bits, command bits)
PROTOCOLS = {
    "NEC": (8, 8),
    "NECext": (16, 16),
    "NEC42": (13, 8),
    "Samsung32": (8, 8),
    "RC5": (5, 6),
    "RC5X": (5, 7),
    "RC6": (8, 8),
    "SIRC": (5, 7),
    "SIRC15": (8, 7),
    "SIRC20": (13, 7),
    "Kaseikyo": (26, 10),
    "Pioneer": (8, 8),
}


def git(*args, data=None):
    result = subprocess.run(
        ["git", "-C", str(SOURCE), *args], input=data, capture_output=True
    )
    if result.returncode:
        sys.exit(f"git {args[0]} failed: {result.stderr.decode(errors='replace')}")
    return result.stdout


def tree(revision):
    files = {}
    for entry in git("ls-tree", "-r", "-z", revision).decode().split("\0"):
        if entry:
            meta, path = entry.split("\t", 1)
            if path.endswith(".ir"):
                files[path] = meta.split()[2]
    return files


def read_blobs(blob_ids):
    ids = sorted(set(blob_ids))
    raw = git("cat-file", "--batch", data="\n".join(ids).encode())
    blobs, pos = {}, 0
    while pos < len(raw):
        end = raw.index(b"\n", pos)
        blob_id, _, size = raw[pos:end].split()
        start = end + 1
        pos = start + int(size)
        blobs[blob_id.decode()] = raw[start:pos].decode("utf-8", "replace")
        pos += 1
    return blobs


def little_endian(value):
    return int.from_bytes(bytes.fromhex(value), "little")


def raw_data(text):
    return set(re.findall(r"(?m)^data: *(.*?)\s*$", text))


def parse_signals(text, skipped):
    signals = []
    for block in re.split(r"(?m)^(?=name:)", text.replace("\r", ""))[1:]:
        fields = dict(re.findall(r"(?m)^(\w+): *(.*?) *$", block))
        name = fields.get("name")
        kind = fields.get("type")
        if not name:
            skipped["unnamed signal"] += 1
        elif kind == "parsed":
            protocol = fields["protocol"]
            address = little_endian(fields["address"])
            command = little_endian(fields["command"])
            bits = PROTOCOLS.get(protocol)
            if bits is None:
                skipped[f"unsupported protocol {protocol}"] += 1
            elif address >> bits[0] or command >> bits[1]:
                skipped[f"out of range {protocol} value"] += 1
            else:
                signals.append([name, protocol, address, command])
        elif kind == "raw":
            pattern = [int(value) for value in fields["data"].split()]
            frequency = int(fields["frequency"])
            if not pattern or min(pattern) <= 0 or frequency <= 0:
                skipped["invalid raw signal"] += 1
            elif sum(pattern) > MAX_PATTERN_MICROS:
                skipped["raw signal longer than 2 s"] += 1
            else:
                signals.append([name, frequency, pattern])
        else:
            skipped[f"unknown type {kind}"] += 1
    return signals


def brand_name(folder):
    return BRAND_NAMES.get(folder, folder.replace("_", " "))


def model_name(path, folder, brand):
    stem = re.sub(r"[\s_]+", " ", Path(path).stem).strip(" .")
    prefixes = {folder.replace("_", " "), brand, brand.replace(" ", "")}
    for prefix in sorted(prefixes, key=len, reverse=True):
        match = re.match(re.escape(prefix) + r"[ -]+(?=\S)", stem, re.I)
        if match:
            return stem[match.end():]
    return stem


def select_files(head, cutoff, blobs, excluded):
    old_blobs = set(cutoff.values())
    old_raw = set().union(*(raw_data(blobs[blob]) for blob in old_blobs))
    for path, blob in sorted(head.items()):
        parts = path.split("/")
        if parts[0] not in CATEGORIES:
            continue
        if len(parts) < 3 or parts[1] in NOT_A_BRAND:
            excluded["no brand"].append(path)
        elif blob in old_blobs or path in cutoff:
            excluded["older than the CC0 licence"].append(path)
        elif raw_data(blobs[blob]) & old_raw:
            excluded["raw data copied from an older file"].append(path)
        elif path in UNCLEAR_SOURCE:
            excluded["unclear source"].append(path)
        else:
            yield path


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    if not (SOURCE / ".git").exists():
        sys.exit(f"Missing clone: {SOURCE}")
    if subprocess.run(
        ["git", "-C", str(SOURCE), "cat-file", "-e", CC0_COMMIT + "^{commit}"],
        capture_output=True,
    ).returncode:
        sys.exit(
            "The CC0 commit is missing from the clone. Run:\n"
            f"  git -C references/Flipper-IRDB fetch --depth 1 origin {CC0_COMMIT}"
        )

    commit = git("rev-parse", "HEAD").decode().strip()
    head, cutoff = tree("HEAD"), tree(CC0_COMMIT)
    wanted = [b for p, b in head.items() if p.split("/")[0] in CATEGORIES]
    blobs = read_blobs([*wanted, *cutoff.values()])

    excluded, skipped = defaultdict(list), Counter()
    brands = {name: [] for name in POPULAR_BRANDS}
    for path in select_files(head, cutoff, blobs, excluded):
        signals = parse_signals(blobs[head[path]], skipped)
        if not signals:
            excluded["no usable signal"].append(path)
            continue
        top, folder = path.split("/")[:2]
        brand = brand_name(folder)
        brands.setdefault(brand, []).append({
            "category": CATEGORIES[top],
            "model": model_name(path, folder, brand),
            "signals": signals,
        })

    database = {
        "version": 1,
        "source": {
            "name": "Flipper-IRDB",
            "url": "https://github.com/Lucaslhm/Flipper-IRDB",
            "commit": commit,
            "license": "CC0-1.0",
        },
        "brands": [
            {"name": name, "profiles": brands[name]}
            for name in sorted(brands, key=str.casefold)
        ],
    }
    payload = json.dumps(database, ensure_ascii=False, separators=(",", ":")).encode()
    if len(payload) > MAX_OUTPUT_BYTES:
        sys.exit(f"Output too large: {len(payload)} bytes")
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_bytes(payload)
    report(brands, excluded, skipped, len(payload))


def report(brands, excluded, skipped, size):
    profiles = [p for items in brands.values() for p in items]
    signals = [s for p in profiles for s in p["signals"]]
    print(f"{OUTPUT.relative_to(ROOT).as_posix()}: {size / 1024:.1f} KiB")
    print(
        f"{len(set(CATEGORIES.values()))} categories, "
        f"{sum(bool(v) for v in brands.values())} brands with profiles, "
        f"{len(profiles)} profiles, {len(signals)} signals"
    )
    for category in dict.fromkeys(CATEGORIES.values()):
        names = [b for b, v in brands.items() if any(p["category"] == category for p in v)]
        count = sum(p["category"] == category for p in profiles)
        print(f"  {category}: {len(names)} brands, {count} profiles")
    print("Protocols:", dict(Counter(s[1] if len(s) == 4 else "raw" for s in signals)))
    print("Excluded files:", {k: len(v) for k, v in excluded.items()})
    print("Skipped signals:", dict(skipped))

    old = defaultdict(Counter)
    for path in excluded["older than the CC0 licence"]:
        top, folder = path.split("/")[:2]
        old[brand_name(folder).casefold()][CATEGORIES[top]] += 1
    print("Popular brands:")
    for name in POPULAR_BRANDS:
        included = Counter(p["category"] for p in brands[name])
        unlicensed = old[name.casefold()]
        status = "included" if included else "MISSING"
        print(f"  {name}: {status} {dict(included)}, pre-CC0 only: {dict(unlicensed)}")


if __name__ == "__main__":
    main()
