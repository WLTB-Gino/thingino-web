#!/usr/bin/env python3
"""Smoke-test the built static site against a local server."""
import glob
import random
import urllib.request
import yaml

BASE = "http://localhost:8123"


def get(path):
    try:
        return urllib.request.urlopen(BASE + path, timeout=10).status
    except Exception as e:
        return str(e)


paths = [
    "/", "/cameras/", "/installation.html", "/mtdcalc.html", "/ramcalc.html",
    "/timer.html", "/cloner.html", "/about.html",
    "/assets/main.css", "/assets/js/cameras-index.js",
    "/assets/js/diagram.js", "/assets/js/static_tools.js",
    "/assets/img/camera-placeholder.svg",
]
ok = fail = 0
for p in paths:
    s = get(p)
    flag = "OK" if s == 200 else "FAIL"
    if s != 200:
        fail += 1
    else:
        ok += 1
    print(f"{flag} {s} {p}")

docs = sorted(glob.glob("_cameras/*.md"))
page_fail = img_fail = 0
for f in docs:
    fm = yaml.safe_load(open(f).read().split("---")[1])
    slug = fm["slug"].replace("+", "-").replace("_", "-")
    if get(f"/cameras/{slug}/") != 200:
        print("PAGE FAIL", slug)
        page_fail += 1
    if fm.get("image") and get(f"/assets/img/cameras/{fm['slug']}-card.webp") != 200:
        print("IMG FAIL", fm["slug"])
        img_fail += 1
print(f"checked {len(docs)} camera pages: page_fail={page_fail} img_fail={img_fail}")
print(f"TOTAL ok={ok} fail={fail}")
