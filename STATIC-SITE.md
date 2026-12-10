# Static rebuild of thingino.com

This branch replaces the Rails application with a statically generated site
(Jekyll). Same content, no database, no server-side application.

## Why

- The site is almost entirely data rendering (camera catalog) plus client-side
  JS tools (mtdcalc, ramcalc, timer, cloner guide). Nothing needs a backend.
- Deploys anywhere: GitHub Pages, Cloudflare Pages, or any static host.
- Camera entries become version-controlled YAML files — adding a camera is a
  pull request with a diff anyone can review.

## Layout

- `_config.yml` — Jekyll config; cameras are a collection with permalink /cameras/:slug/
- `data/cameras/*.yml` — one file per camera hardware profile
- `data/images/` — camera photos (scraped once from the old Rails app via
  `tools/scrape_images.py`)
- `_layouts/`, `_includes/` — page templates; card icons render from the data
- `assets/js/diagram.js` — board-diagram pinpoint overlay (ports the Rails
  interactive module-diagram behaviour)
- `assets/js/cameras-index.js` — client-side catalog filter (replaces the
  Rails POST /cameras/filter)
- `assets/js/static_tools.js` — mtdcalc / ramcalc / timer (verbatim from the
  Rails app; already client-side)
- `tools/export_cameras.py` — one-time production.sqlite3 -> YAML export
- `tools/scrape_images.py` — one-time image migration from the live site
- `tools/sync_firmware_builds.py` — CI job: refresh download links from
  thingino-firmware GitHub releases (replaces FirmwareBuildsSync)
- `.github/workflows/static-site.yml` — build + GitHub Pages deploy

## Camera data schema

```yaml
id: 133                      # legacy DB id (reference only)
slug: roku-indoor-camera-se-133
name: Roku Indoor Camera SE
manufacturer: Roku
model: Indoor Camera SE
variant: null
soc: T31X
sensor: GC2053
sensor_mp: 2                 # megapixels (for the card icon)
wifi_module: ATBM6031
bands: ["2.4"]               # derived; review before publish
ethernet: false
ptz: false                   # derived from firmware profile MOTORS=y
flash_mb: 16                 # derived from firmware profile FLASH_SIZE_MB
secure_boot: true            # OTP secure boot — card gets a warning tint
cloner_mode: false
verdict: null                # excellent|good|fair|poor|terrible (💩 = terrible)
verdict_reason: null         # shown on the detail page verdict box
description: null            # long-form markdown
installation: null           # markdown install notes
image: roku-indoor-camera-se-133.webp
diagrams:                    # board layout images with pinpoints
  - image: enz-s37i/S37-front.jpg
    title: Front
    pinpoints:               # [{id,label,description,x,y}] x/y in percent
      - {id: IR-CUT1, label: IR-CUT pin 1, x: 4.9, y: 35.7}
firmware:
  stable:   {release: firmware-2026-11-05, file: thingino-....bin, url: https://...}
  prerelease: {...}          # master branch builds
review_status: confirmed     # or: pending (hidden from catalog)
```

Fields marked "derived" were auto-filled from the firmware tree during export;
curators should spot-check them.

## Building locally

    jekyll serve

Requires Ruby + `gem install jekyll`. No database, no Node toolchain.

## Adding a camera

1. Copy an existing YAML file in `data/cameras/` as a starting point.
2. Fill in the hardware fields; add `verdict` + `verdict_reason` if you have
   an opinion worth explaining.
3. Drop a product photo into `data/images/` (see schema for naming).
4. Open a pull request. CI builds the site; the preview shows your camera.

## Deploy targets

The GitHub Actions workflow deploys to GitHub Pages on push to `main`. For
Cloudflare Pages, point the build command at `jekyll build` with output
`_site` — nothing else changes.
