#!/usr/bin/env python3
"""Move scraped images into the Jekyll asset tree.

- data/images/<slug>.webp        -> assets/img/cameras/<slug>.webp
- data/images/<slug>-card.webp   -> assets/img/cameras/<slug>-card.webp (grid thumbs)
- data/images/diagrams/<slug>/*  -> assets/img/diagrams/<slug>/<file>

Usage: python3 tools/place_images.py
"""
import glob
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "data", "images")
DST_CAM = os.path.join(ROOT, "assets", "img", "cameras")
DST_DIAG = os.path.join(ROOT, "assets", "img", "diagrams")

os.makedirs(DST_CAM, exist_ok=True)
os.makedirs(DST_DIAG, exist_ok=True)

n = 0
for f in glob.glob(os.path.join(SRC, "*.webp")):
    shutil.copy2(f, DST_CAM)
    n += 1

d = 0
for sub in glob.glob(os.path.join(SRC, "diagrams", "*")):
    if not os.path.isdir(sub):
        continue
    name = os.path.basename(sub)
    dest = os.path.join(DST_DIAG, name)
    os.makedirs(dest, exist_ok=True)
    for f in glob.glob(os.path.join(sub, "*")):
        shutil.copy2(f, dest)
        d += 1

print(f"placed {n} camera images -> {os.path.relpath(DST_CAM, ROOT)}, {d} diagram files -> {os.path.relpath(DST_DIAG, ROOT)}")

# Reconcile: for every camera doc, verify the referenced card image actually
# exists on disk; clear `image` otherwise so templates fall back to the
# placeholder instead of emitting 404s.
import yaml

fixed = kept = 0
for f in glob.glob(os.path.join(ROOT, "_cameras", "*.md")):
    s = open(f).read()
    if not s.startswith("---\n"):
        continue
    end = s.index("\n---\n", 4)
    data = yaml.safe_load(s[4:end])
    img = data.get("image")
    if not img:
        continue
    stem = img[:-5] if img.endswith(".webp") else img
    # card thumb lives at <stem>-card.webp next to the full-size <stem>.webp
    if os.path.exists(os.path.join(DST_CAM, f"{stem}-card.webp")) or os.path.exists(os.path.join(DST_CAM, img)):
        kept += 1
        continue
    data["image"] = None
    import io
    buf = io.StringIO()
    yaml.safe_dump(data, buf, sort_keys=False, allow_unicode=True, width=1000)
    open(f, "w").write("---\n" + buf.getvalue() + "---\n")
    fixed += 1
print(f"image check: {kept} have card image, {fixed} cleared (no file on disk)")
