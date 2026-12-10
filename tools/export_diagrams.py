#!/usr/bin/env python3
"""Fold module_diagrams (title/description/pinpoints) into _cameras/*.md."""
import glob
import json
import re
import sqlite3
import sys

import yaml

DB = sys.argv[1] if len(sys.argv) > 1 else "/home/gino/.gino/workspace/uploads/8113382039/production.sqlite3"

conn = sqlite3.connect(DB)
conn.row_factory = sqlite3.Row

added = 0
FM_RE = re.compile(r"\A---\n(.*?)\n---\n", re.DOTALL)

def read_doc(path):
    s = open(path).read()
    m = FM_RE.match(s)
    if not m:
        return None, s
    return yaml.safe_load(m.group(1)), s

def write_doc(path, data, body):
    import io
    buf = io.StringIO()
    yaml.safe_dump(data, buf, sort_keys=False, allow_unicode=True, width=1000)
    open(path, "w").write("---\n" + buf.getvalue() + "---\n")

for f in sorted(glob.glob("_cameras/*.md")):
    d, body = read_doc(f)
    if d is None:
        print(f"no front matter in {f}", file=sys.stderr)
        continue
    cam = conn.execute("SELECT * FROM cameras WHERE id=?", (d["id"],)).fetchone()
    if not cam:
        continue
    diags = conn.execute("SELECT * FROM module_diagrams WHERE camera_id=?", (cam["id"],)).fetchall()
    if not diags:
        continue
    slug = d["slug"]
    dl = []
    for dg in diags:
        pin = json.loads(dg["pinpoints"]) if dg["pinpoints"] else []
        pin = [{k: v for k, v in p.items() if k in ("id", "label", "description", "x", "y") and v not in (None, "")} for p in pin]
        # use the blob's uploaded filename — that's the name the scraper saved on disk
        brow = conn.execute(
            "SELECT b.filename FROM active_storage_attachments a JOIN active_storage_blobs b ON a.blob_id=b.id "
            "WHERE a.record_type='ModuleDiagram' AND a.record_id=?", (dg["id"],)
        ).fetchone()
        fname = brow["filename"] if brow else f"{dg['title']}.jpg"
        dl.append({
            "image": f"{slug}/{fname}",
            "title": dg["title"],
            "description": dg["description"] or None,
            "pinpoints": pin,
        })
    d["diagrams"] = dl
    write_doc(f, d, body)
    added += 1

print(f"diagrams added to {added} camera files")
