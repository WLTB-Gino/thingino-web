// Client-side camera filtering for the static catalog.
// The Rails app filtered server-side; here it's pure JS over the rendered grid.
(function () {
  "use strict";

  var input = document.getElementById("filter-text");
  var reset = document.getElementById("filter-reset");
  var grid = document.getElementById("camera-grid");
  if (!input || !grid) return;

  var cards = Array.prototype.slice.call(grid.querySelectorAll(".camera-card"));

  function apply() {
    var q = input.value.trim().toLowerCase();
    var terms = q.split(/\s+/).filter(Boolean);
    var shown = 0;
    cards.forEach(function (card) {
      var hay = [
        card.getAttribute("data-name"),
        card.getAttribute("data-soc"),
        card.getAttribute("data-sensor"),
        card.getAttribute("data-manufacturer")
      ].join(" ").toLowerCase();
      var ok = terms.every(function (t) { return hay.indexOf(t) !== -1; });
      card.hidden = !ok;
      if (ok) shown++;
    });
    if (reset) reset.hidden = !q;
  }

  input.addEventListener("input", apply);
  if (reset) reset.addEventListener("click", function () {
    input.value = "";
    apply();
    input.focus();
  });
})();
