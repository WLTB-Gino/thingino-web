---
layout: default
title: Installation
permalink: /installation.html
---

<div class="container page-content">
  <h1>Installation</h1>

  <p>
    How you install thingino depends on your camera. Check the
    <a href="{{ '/cameras/' | relative_url }}">catalog</a> entry for your model first —
    it lists known install paths and any secure-boot warnings.
  </p>

  <h2>Which method?</h2>

  <dl class="meta">
    <dt>SD card installer</dt>
    <dd>The usual path where supported: write an installer image to a microSD card, insert, power cycle. The installer flashes thingino from the card.</dd>
    <dt>USB cloner</dt>
    <dd>For cameras with a USB port wired to the SoC (many expose USB only through the WiFi module internally). Uses the thingino cloner tool over USB.</dd>
    <dt>Serial / bootloader</dt>
    <dd>The fallback: attach a UART adapter and load firmware through the bootloader. Slower, needs opening the case, but works when nothing else does.</dd>
  </dl>

  <h2>Secure boot warning</h2>
  <p>
    Cameras marked with the 🔒 icon have OTP-fused secure boot: the factory burned keys at
    manufacture and only vendor-signed firmware will boot. There is no software workaround —
    the device will simply not start with unsigned firmware. Do not attempt to flash these
    unless a documented install path exists in the catalog or wiki.
  </p>

  <h2>Updating an existing thingino install</h2>
  <p>
    From the camera shell: <code>sysupgrade -f</code> flashes a new image,
    <code>sysupgrade -f -B</code> preserves settings across the flash. Plain
    <code>sysupgrade</code> resolves the latest published image for your camera profile.
    The web UI's System → Upgrade page does the same from the browser.
  </p>

  <h2>Getting help</h2>
  <p>
    The <a href="https://github.com/themactep/thingino-firmware/wiki">wiki</a> has detailed
    per-step instructions and per-camera notes; the
    <a href="https://thingineers.com">Thingineers</a> Discord is where the developers and
    most users hang out.
  </p>
</div>
