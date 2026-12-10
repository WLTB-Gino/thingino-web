#!/usr/bin/env python3
"""Refresh data/cameras/*.yml firmware links from thingino-firmware GitHub releases.

Replaces the Rails app's FirmwareBuildsSync service. For each camera with a known
firmware profile name (derived from its exported firmware file name), checks the
latest releases (ciao tag_prefix firmware-, master tag_prefix master-, aperto/
piuma similarly) and updates the 'firmware' block if a matching asset exists.

Run in CI before `jekyll build` so download links stay current without touching
the curated fields. Failure -> keep existing links (caller warns).

Usage: python3 tools/sync_firmware_builds.py [--data data/cameras] [--repo themactep/thingino-firmware]
"""
import argparse
import glob
import json
import os
import re
import sys
import urllib.request

BRANCHES = {
    "stable":     {"tag_prefix": "firmware-"},
    "prerelease": {"tag_prefix": "master-"},
    "aperto":     {"tag_prefix": "aperto-"},
    "piuma":      {"tag_prefix": "piuma-"},
}


def github_api(url, token=None):
    req = urllib.request.Request(url, headers={"User-Agent": "thingino-web-sync"})
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def releases(repo, token):
    out = []
    page = 1
    while True:
        batch = github_api(f"https://api.github.com/repos/{repo}/releases?per_page=100&page={page}", token)
        if not batch:
            break
        out.extend(batch)
        page += 1
        if page > 20:
            break
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", default=None)
    ap.add_argument("--repo", default="themactep/thingino-firmware")
    ap.add_argument("--token-env", default="GH_TOKEN")
    args = ap.parse_args()

    data_dir = args.data or os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "cameras")
    token = os.environ.get(args.token_env)

    rels = releases(args.repo, token)
    # tag_prefix -> newest release object
    latest = {}
    for r in rels:
        if r.get("draft"):
            continue
        tag = r.get("tag_name", "")
        for key, cfg in BRANCHES.items():
            if tag.startswith(cfg["tag_prefix"]):
                if key not in latest:
                    latest[key] = {"tag": tag, "assets": {a["name"]: a["browser_download_url"] for a in r.get("assets", [])}}
                break

    updated = 0
    checked = 0
    for f in sorted(glob.glob(os.path.join(data_dir, "*.yml"))):
        # minimal parse: keep YAML as text, swap only the firmware block
        import yaml
        doc = yaml.safe_load(open(f))
        if not doc or doc.get("review_status") != "confirmed":
            continue
        checked += 1
        old = doc.get("firmware") or {}
        new = {}
        for key in ("stable", "prerelease", "aperto", "piuma"):
            if key not in latest:
                continue
            # asset name = thingino-<profile>.bin where profile comes from the current record
            profile = None
            for k in ("stable", "prerelease", "ciao", "aperto", "piuma"):
                rec = old.get(k)
                if rec and rec.get("file"):
                    profile = rec["file"]
                    break
            if not profile:
                break
            asset = latest[key]["assets"].get(profile)
            if asset:
                new[key] = {"release": latest[key]["tag"], "file": profile, "url": asset}
        if new and new != old:
            doc["firmware"] = new
            yaml.safe_dump(doc, open(f, "w"), sort_keys=False, allow_unicode=True, width=1000)
            updated += 1

    print(f"sync: checked {checked} cameras, updated {updated} firmware blocks")


if __name__ == "__main__":
    main()
