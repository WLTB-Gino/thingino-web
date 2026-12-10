---
layout: default
title: "Ingenic USB Cloner Tool and Guide"
permalink: /cloner.html
use_tool_js: true
---


<article class="tool-page cloner-page mb-5">
  <header class="mb-4">
    <h1 class="mb-3 text-orange">Ingenic USB Cloner Tool and Guide</h1>
    <p>This page mirrors the legacy Thingino USB Cloner guide so the downloads, screenshots, and walkthrough remain available directly in the catalog site.</p>
  </header>

  <div class="alert alert-success lead">
    <p>The Thingino project provides a <a href="https://webflash.thingino.com/">browser-based flashing utility</a> as an alternative to closed-source cloner applications. The tool performs the same flashing operations through a standard web interface without requiring any additional software installation.</p>
    <p class="mb-0">The web flasher depends on the Web Serial API, which is currently available in Chromium-based browsers such as Chrome, Edge, and Chromium.</p>
  </div>

  <h2>Downloads</h2>

  <div class="d-flex flex-column flex-md-row gap-3 mt-3 mb-4">
    
      <i class="bi bi-ubuntu me-2"></i>Cloner for Linux (legacy)
    
    
      <i class="bi bi-windows me-2"></i>Cloner for Windows (legacy)
    
    
      <i class="bi bi-journal-bookmark me-2"></i>Quick Guide (PDF)
    
  </div>

  <h2>Application Setting</h2>

  <p>Download the cloner bundle for your operating system using the links above, extract it to a working directory, then open the <samp>cloner</samp> directory.</p>
  <p>Make sure you have a folder named <samp>0_Firmware_Root</samp> inside the cloner directory before opening the cloner application.</p>

  <div class="cloner-page__gallery my-4">
    
    <p>Click the <strong>Config</strong> button in the top-right corner. Under the <strong>INFO</strong> tab, select platform <strong>T</strong> and choose the correct SoC variant for your device.</p>

    
    <p>In the <strong>Board</strong> dropdown, select the appropriate <samp>sfc_nor_writer_full.cfg</samp> profile for the chosen SoC.</p>

    
    <p>On the <strong>POLICY</strong> tab, use the <strong>...</strong> button in the <strong>setting</strong> column to select the firmware image you want to write.</p>

    
    

    <p>Click <strong>Save</strong> to return to the main screen, then click <strong>Start</strong>.</p>

    
    
  </div>

  <p>Plug the USB cable into the device, leaving the other end unplugged. Short pins 5 and 6 on the flash chip, not on the SoC or another chip, using the reference images below.</p>

  <div class="cloner-page__chip-images my-4">
    
    
  </div>

  <p>While maintaining the short, connect the USB cable to the computer. Wait a couple of seconds, then release the short. It can take up to 30 seconds for Cloner to recognize the device.</p>
  <p>Check Device Manager on Windows or <samp>dmesg</samp> on Linux for the Ingenic Cloner device.</p>

  <p></p>

  <p>Once all progress bars turn green, the flash operations are complete.</p>

  <h2>Video</h2>

  <p>Using Cloner to flash firmware over USB.</p>
  <div class="ratio ratio-16x9">
    <iframe src="https://www.youtube.com/embed/nqjejNizvC0?si=avzrENkhZht_dex4" title="Using Cloner to flash firmware over USB" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" referrerpolicy="strict-origin-when-cross-origin" allowfullscreen></iframe>
  </div>
</article>
