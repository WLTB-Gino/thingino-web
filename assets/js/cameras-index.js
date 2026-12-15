// Client-side camera filtering for the static catalog (homepage + /cameras/).
// The Rails app filtered server-side; here it's pure JS over the rendered grid.
// Text search covers name/manufacturer/SoC/sensor/WiFi module; <select data-attr>
// controls filter individual attributes (band membership, booleans, exact values).
(function () {
  "use strict";

  var bar = document.getElementById("camera-filter");
  var input = document.getElementById("filter-text");
  var reset = document.getElementById("filter-reset");
  var grid = document.getElementById("camera-grid");
  if (!bar || !grid) return;

  var cards = Array.prototype.slice.call(grid.querySelectorAll(".camera-card"));
  var selects = Array.prototype.slice.call(bar.querySelectorAll("select[data-attr]"));
  var count = document.getElementById("filter-count");
  if (count) count.dataset.total = count.textContent;

  function cardMatches(card) {
    var q = input.value.trim().toLowerCase();
    var terms = q.split(/\s+/).filter(Boolean);

    if (terms.length) {
      var hay = [
        card.getAttribute("data-name"),
        card.getAttribute("data-manufacturer"),
        card.getAttribute("data-soc"),
        card.getAttribute("data-sensor"),
        card.getAttribute("data-wifi")
      ].join(" ").toLowerCase();
      for (var t = 0; t < terms.length; t++) {
        if (hay.indexOf(terms[t]) === -1) return false;
      }
    }

    for (var i = 0; i < selects.length; i++) {
      var sel = selects[i];
      var v = sel.value;
      if (!v) continue;
      var raw = card.getAttribute("data-" + sel.getAttribute("data-attr")) || "";
      if (sel.hasAttribute("data-kind-band")) {
        var bands = raw.split(" ");
        if (v === "__dual") {
          if (bands.indexOf("2.4") === -1 || bands.indexOf("5") === -1) return false;
        } else if (bands.indexOf(v) === -1) {
          return false;
        }
      } else if (sel.hasAttribute("data-kind-bool")) {
        var truthy = raw === "true";
        if ((v === "true") !== truthy) return false;
      } else if (raw !== v) {
        return false;
      }
    }
    return true;
  }

  function active() {
    if (input.value.trim() !== "") return true;
    for (var i = 0; i < selects.length; i++) {
      if (selects[i].value !== "") return true;
    }
    return false;
  }

  function apply() {
    var shown = 0;
    cards.forEach(function (card) {
      var ok = cardMatches(card);
      card.hidden = !ok;
      if (ok) shown++;
    });
    if (reset) reset.hidden = !active();
    if (count) {
      count.textContent = active()
        ? "showing " + shown + " of " + cards.length + " cameras"
        : count.dataset.total;
    }
  }

  input.addEventListener("input", apply);
  selects.forEach(function (sel) { sel.addEventListener("change", apply); });
  if (reset) reset.addEventListener("click", function () {
    input.value = "";
    selects.forEach(function (s) { s.value = ""; });
    apply();
    input.focus();
  });
})();
