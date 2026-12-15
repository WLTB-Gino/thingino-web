---
layout: default
title: Camera catalog
use_filter_js: true
permalink: /cameras/
---

<div class="container">
  <div class="catalog-head">
    <h1>Supported cameras</h1>
    <span class="count" id="filter-count">{{ site.cameras | where: "review_status", "confirmed" | size }} cameras</span>
  </div>
  {% include camera-filter.html %}

  <p>
    Icons on each card: <span class="cam-icon icon-band">wifi band</span> ·
    <span class="cam-icon icon-mp">sensor MP</span> ·
    <span class="cam-icon icon-ptz">PTZ</span> ·
    <span class="cam-icon icon-eth">ethernet</span> ·
    <span class="cam-icon icon-cloner">cloner</span> ·
    <span class="cam-icon icon-secboot">🔒 secure boot (check install path!)</span> ·
    <span class="cam-icon verdict-terrible">💩 verdict</span>
  </p>

  {% assign confirmed = site.cameras | where: "review_status", "confirmed" | sort: "name" %}
  <div class="camera-grid" id="camera-grid">
    {% for cam in confirmed %}
      {% include camera-card.html camera=cam %}
    {% endfor %}
  </div>

  <p class="text-muted">
    Own a camera that's missing? New entries are a pull request —
    see <a href="https://github.com/thingino/thingino-web">thingino-web</a>.
  </p>
</div>
