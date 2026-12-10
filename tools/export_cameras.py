#!/usr/bin/env python3
"""Export: production.sqlite3 -> _cameras/*.md (Jekyll collection docs with front matter).

Sources:
  - SQLite DB (cameras + firmware_builds tables)
  - thingino-firmware/configs/cameras*/ for enrichment (PTZ flag + flash size)

Usage:
  python3 tools/export_cameras.py <path/to/production.sqlite3> [--fw-tree path]

Derived fields (review before publish):
  ptz:      BR2_PACKAGE_THINGINO_MOTORS=y in the matching firmware profile
  flash_mb: FLASH_SIZE_MB in the matching profile defconfig
  bands:    parsed from wireless_module ("ATBM6031+ATBM6062S" -> ["2.4","5"])
"""
import argparse
import glob
import os
import re
import sqlite3
import sys

import yaml

BAND_2G = re.compile(r"atbm60|atbm61|atbm64|atb61|rtl818|rtl871|rtl8192|rtl881|rtl882|rtl5370|rt5370|rt5372|rtl8131|rtl8731|ssv6|hi3881|hi1131|xradio|wq9001|mt76|syn4343|aic8800|zt9101|txw901", re.I)
BAND_5G = re.compile(r"atbm606[02]|atbm6162|atbm6441|atbm6461|rtl8812|rtl8821|rtl8822|rtl8192|mt7612|mt79|wq9001", re.I)


def derive_bands(mod):
    if not mod or not mod.strip():
        return []
    bands = []
    for token in [t.strip() for t in mod.split("+") if t.strip()]:
        if BAND_2G.search(token):
            bands.append("2.4")
        if BAND_5G.search(token):
            bands.append("5")
    return sorted(set(bands))


def slugify(mfr, model, variant, cid):
    base = "-".join(x.strip() for x in (mfr, model, variant) if x and x.strip()).lower()
    base = re.sub(r"[^a-z0-9-]+", "-", base)
    base = re.sub(r"-+", "-", base).strip("-")
    return base or f"camera-{cid}"


def profile_dir(fw_tree, firmware_link):
    if not firmware_link:
        return None
    profile = re.sub(r"\.bin$", "", re.sub(r"^thingino-", "", firmware_link.strip()))
    hits = glob.glob(os.path.join(fw_tree, "configs", "cameras*", "**", profile), recursive=True)
    dirs = [d for d in hits if os.path.isdir(d)]
    return dirs[0] if dirs else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("db")
    ap.add_argument("--fw-tree", default="../thingino-firmware")
    ap.add_argument("--out", default=None, help="output dir (default: data/cameras)")
    args = ap.parse_args()

    out_dir = args.out or os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "_cameras")
    os.makedirs(out_dir, exist_ok=True)

    conn = sqlite3.connect(args.db)
    conn.row_factory = sqlite3.Row
    cameras = conn.execute("SELECT * FROM cameras ORDER BY manufacturer, model, variant, id").fetchall()

    exported = ptz_count = flash_missing = 0
    seen_slugs = {}

    for c in cameras:
        cid, mfr, model, variant = c["id"], (c["manufacturer"] or "").strip(), (c["model"] or "").strip(), (c["variant"] or "").strip()
        name = " ".join(x for x in (mfr, model, variant) if x)
        slug = slugify(mfr, model, variant, cid)

        # firmware builds (newest first per channel key)
        builds = conn.execute(
            "SELECT branch, release_tag, asset_name, download_url "
            "FROM firmware_builds WHERE camera_id = ? ORDER BY released_at DESC, updated_at DESC", (cid,)
        ).fetchall()
        # branch -> channel mapping from FirmwareBuild::BRANCHES
        BRANCH_CHANNEL = {"ciao": "stable", "master": "prerelease", "aperto": "prerelease", "piuma": "prerelease"}
        fw = {}
        for b in builds:
            branch = b["branch"]
            key = BRANCH_CHANNEL.get(branch, branch)
            if key not in fw:
                fw[key] = {
                    "release": b["release_tag"],
                    "file": b["asset_name"],
                    "url": b["download_url"],
                    "branch": branch,
                }

        # enrichment from firmware tree
        profile = profile_dir(args.fw_tree, c["firmware_link"])
        ptz = flash = None
        ethernet = None if c["ethernet"] is None else bool(c["ethernet"])
        if profile:
            defconfigs = glob.glob(os.path.join(profile, "*_defconfig"))
            if defconfigs:
                txt = open(defconfigs[0]).read()
                ptz = bool(re.search(r"^BR2_THINGINO_MOTORS=y$", txt, re.M))
                m = re.search(r"^FLASH_SIZE_MB=(\d+)$", txt, re.M)
                flash = int(m.group(1)) if m else None
                # profile is ground truth for wired ethernet (DB has some PHY chips recorded as wifi)
                if re.search(r"^BR2_ETHERNET=y$", txt, re.M):
                    ethernet = True
                    ptz_count += 1 if ptz else 0
                flash_missing += 1 if flash is None else 0
                ptz_count += 1 if ptz else 0

        # slug: unique per firmware profile variant; the profile identifies the actual
        # hardware build (e.g. cinnado-d1-t23n-sc2336-atbm6012bx vs the t31l variant)
        profile_hint = (c["firmware_link"] or "").strip()
        if profile_hint:
            p = re.sub(r"\.bin$", "", re.sub(r"^thingino-", "", profile_hint))
            slug = f"{slugify(mfr, model, variant, cid)}-{p}"
        else:
            slug = f"{slugify(mfr, model, variant, cid)}-{cid}"
        # '+' is the wireless-module separator in profiles; Jekyll slugifies it
        # to '-' in URLs, so normalize here (keeps filename == URL slug)
        slug = slug.replace("+", "-")

        record = {
            "id": cid,
            "slug": slug,
            "name": name,
            "manufacturer": mfr,
            "model": model or None,
            "variant": variant or None,
            "soc": (c["soc"] or "").strip() or None,
            "sensor": (c["image_sensor"] or "").strip() or None,
            "wifi_module": (c["wireless_module"] or "").strip() or None,
            "bands": derive_bands(c["wireless_module"]),
            "ethernet": ethernet,
            "ptz": ptz,
            "flash_mb": flash,
            "secure_boot": None if c["secure_boot"] is None else bool(c["secure_boot"]),
            "cloner_mode": None if c["cloner_mode"] is None else bool(c["cloner_mode"]),
            "verdict": None,
            "verdict_reason": None,
            "description": (c["description"] or "").strip() or None,
            "installation": (c["installation"] or "").strip() or None,
            "image": f"{slug}.webp",
            "image_ok": None,
            "diagrams": [],
            "hand_schema_version": 1,
            "firmware": fw or None,
            "review_status": "confirmed" if c["review_status"] == 0 else "pending",
        }

        with open(os.path.join(out_dir, f"{slug}.md"), "w") as fh:
            fh.write("---\nlayout: camera\n")
            yaml.safe_dump(record, fh, sort_keys=False, allow_unicode=True, width=1000)
            fh.write("---\n")

        seen_slugs[slug] = cid
        exported += 1

    dupes = [s for s, n in __import__("collections").Counter(seen_slugs.keys()).items() if n > 1]
    if dupes:
        print("WARNING duplicate slugs:", dupes, file=sys.stderr)
        sys.exit(1)

    print(f"Exported {exported} cameras | PTZ derived: {ptz_count} | no FLASH_SIZE_MB in profile: {flash_missing}")


if __name__ == "__main__":
    main()
