#!/usr/bin/env python3
"""Scrape camera images from the live thingino.com Rails app.

- /cameras index  -> 256px card variant per camera (decode blob id from signed token)
- /cameras/<id>   -> full-size blob + module-diagram blobs

Output: data/images/<slug>.webp (full-size), data/images/<slug>-card.webp (256px variant)
        data/images/diagrams/<camera-slug>/<title>.jpg

Usage: python3 tools/scrape_images.py <db-path> [--fw-tree path] [--base URL]
"""
import argparse
import base64
import json
import os
import re
import sqlite3
import sys
import time
import urllib.request

UA = {"User-Agent": "Mozilla/5.0 (compatible; thingino-site-migration/1.0)"}


def fetch(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read()


def decode_blob_id(token):
    """blob token = base64url({"_rails":{"data":<id>,"pur":"blob_id"}})--<digest>"""
    b64 = token.split("--")[0]
    b64 += "=" * (-len(b64) % 4)
    try:
        obj = json.loads(base64.urlsafe_b64decode(b64))
        return int(obj["_rails"]["data"])
    except Exception:
        return None


def slugify(mfr, model, variant, cid):
    base = "-".join(x.strip() for x in (mfr, model, variant) if x and x.strip()).lower()
    base = re.sub(r"[^a-z0-9-]+", "-", base)
    base = re.sub(r"-+", "-", base).strip("-")
    return (base or f"camera-{cid}")


def profile_slug(firmware_link):
    if not firmware_link:
        return None
    p = re.sub(r"\.bin$", "", re.sub(r"^thingino-", "", firmware_link.strip()))
    return p or None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("db")
    ap.add_argument("--fw-tree", default="../thingino-firmware")
    ap.add_argument("--base", default="https://thingino.com")
    ap.add_argument("--out", default=None)
    args = ap.parse_args()

    out = args.out or os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "images")
    os.makedirs(out, exist_ok=True)
    os.makedirs(os.path.join(out, "diagrams"), exist_ok=True)

    conn = sqlite3.connect(args.db)
    conn.row_factory = sqlite3.Row
    cams = conn.execute("SELECT * FROM cameras ORDER BY id").fetchall()

    # camera id -> export slug (same scheme as export_cameras.py)
    def slug_for(c):
        mfr, model, variant = (c["manufacturer"] or "").strip(), (c["model"] or "").strip(), (c["variant"] or "").strip()
        base = slugify(mfr, model, variant, c["id"])
        p = profile_slug(c["firmware_link"])
        return f"{base}-{p}" if p else f"{base}-{c['id']}"

    # 1) index page -> card images (256px variants) for confirmed cameras
    html = fetch(f"{args.base}/cameras").decode("utf-8", "replace")
    img_re = re.compile(r'src="(/rails/active_storage/representations/proxy/([^"]+)/([^"]+)/(?:[^"]+))"')
    got_card = 0
    for m in img_re.finditer(html):
        path, blob_token, filename = m.group(1), m.group(2), m.group(3)
        blob_id = decode_blob_id(blob_token)
        if blob_id is None:
            continue
        row = conn.execute(
            "SELECT record_id FROM active_storage_attachments WHERE blob_id=? AND record_type='Camera'", (blob_id,)
        ).fetchone()
        if not row:
            continue
        cam = conn.execute("SELECT * FROM cameras WHERE id=?", (row["record_id"],)).fetchone()
        if not cam:
            continue
        dest = os.path.join(out, f"{slug_for(cam)}-card.webp")
        if not os.path.exists(dest):
            data = fetch(args.base + path)
            open(dest, "wb").write(data)
        got_card += 1
    print(f"card images fetched: {got_card}")

    # 2) per-camera show pages -> full-size blob + diagrams
    got_full = got_diag = 0
    for cam in cams:
        slug = slug_for(cam)
        cid = cam["id"]
        try:
            html = fetch(f"{args.base}/cameras/{cid}").decode("utf-8", "replace")
        except Exception as e:
            print(f"  camera {cid}: fetch failed: {e}", file=sys.stderr)
            continue

        def attachment_urls(html):
            # both relative and absolute forms appear in the markup
            rel = re.findall(r'(?:src|href)="(/rails/active_storage/blobs/proxy/[^"]+)"', html)
            abs_ = re.findall(r'(?:src|href)="https?://[^/]+(/rails/active_storage/blobs/proxy/[^"]+)"', html)
            seen, out = set(), []
            for u in rel + abs_:
                if u not in seen:
                    seen.add(u)
                    out.append(u)
            return out

        urls = attachment_urls(html)
        for path in urls:
            token = path.split("/proxy/")[1].split("/")[0]
            filename = path.rsplit("/", 1)[1]
            bid = decode_blob_id(token)
            row = conn.execute(
                "SELECT record_type, record_id FROM active_storage_attachments WHERE blob_id=?", (bid,)
            ).fetchone() if bid else None
            if not row:
                # representations/proxy URLs carry the same signed token; retry
                # without variant path segments if the first lookup failed
                rep = re.findall(r"eyJfcmFpbHMi[^\"/]+", path)
                if rep:
                    bid = decode_blob_id(rep[0])
                    row = conn.execute(
                        "SELECT record_type, record_id FROM active_storage_attachments WHERE blob_id=?", (bid,)
                    ).fetchone() if bid else None
            if not row:
                continue
            if row["record_type"] == "Camera" and row["record_id"] == cid:
                dest = os.path.join(out, f"{slug}.webp")
                if not os.path.exists(dest):
                    open(dest, "wb").write(fetch(args.base + path))
                got_full += 1
            elif row["record_type"] == "ModuleDiagram":
                # attachment record_id = module_diagrams.id; resolve to owning camera
                diag = conn.execute("SELECT camera_id FROM module_diagrams WHERE id=?", (row["record_id"],)).fetchone()
                if diag and diag["camera_id"] == cid:
                    ddir = os.path.join(out, "diagrams", slug)
                    os.makedirs(ddir, exist_ok=True)
                    dest = os.path.join(ddir, filename)
                    if not os.path.exists(dest):
                        open(dest, "wb").write(fetch(args.base + path))
                    got_diag += 1
        time.sleep(0.3)

    print(f"full-size images: {got_full}, diagram files: {got_diag}")


if __name__ == "__main__":
    main()
