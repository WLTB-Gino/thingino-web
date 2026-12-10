// Interactive board-diagram pinpoint overlay.
// Re-implementation of the Rails app's diagram behaviour: hover/tap a pin to
// see its label + description; tooltip follows the pointer; pins highlight.
(function () {
  "use strict";

  function init(canvas) {
    var img = canvas.querySelector("[data-diagram-image]");
    var svg = canvas.querySelector("svg.pinpoints");
    var tip = canvas.querySelector("[data-diagram-tooltip]");
    if (!img || !svg || !tip) return;

    var pins = svg.querySelectorAll(".pin");
    var activePin = null;

    function showTip(pin, cx, cy) {
      var label = pin.getAttribute("data-pin-label") || "";
      var desc = pin.getAttribute("data-pin-desc") || "";
      tip.innerHTML = "<strong>" + label + "</strong>" + (desc ? "<br>" + desc : "");
      tip.style.display = "block";
      positionTip(cx, cy);
    }

    function positionTip(cx, cy) {
      var rect = canvas.getBoundingClientRect();
      var x = cx - rect.left + 14;
      var y = cy - rect.top + 14;
      var tw = tip.offsetWidth, th = tip.offsetHeight;
      if (x + tw > rect.width - 8) x = cx - rect.left - tw - 14;
      if (y + th > rect.height - 8) y = cy - rect.top - th - 14;
      tip.style.left = x + "px";
      tip.style.top = y + "px";
    }

    function hideTip() {
      tip.style.display = "none";
    }

    pins.forEach(function (pin) {
      pin.addEventListener("mouseenter", function (e) {
        pin.classList.add("active");
        showTip(pin, e.clientX, e.clientY);
      });
      pin.addEventListener("mousemove", function (e) {
        positionTip(e.clientX, e.clientY);
      });
      pin.addEventListener("mouseleave", function () {
        pin.classList.remove("active");
        hideTip();
      });
      pin.addEventListener("focus", function () {
        pin.classList.add("active");
        var rect = pin.getBoundingClientRect();
        showTip(pin, rect.left + rect.width / 2, rect.top + rect.height / 2);
      });
      pin.addEventListener("blur", function () {
        pin.classList.remove("active");
        hideTip();
      });
      pin.addEventListener("click", function () {
        if (activePin === pin) {
          pin.classList.remove("active");
          hideTip();
          activePin = null;
        } else {
          if (activePin) activePin.classList.remove("active");
          pin.classList.add("active");
          activePin = pin;
        }
      });
    });

    // touch: tap toggles, tap elsewhere closes
    canvas.addEventListener("touchstart", function (e) {
      if (!e.target.closest(".pin")) {
        if (activePin) {
          activePin.classList.remove("active");
          activePin = null;
          hideTip();
        }
      }
    }, { passive: true });
  }

  document.querySelectorAll("[data-diagram]").forEach(init);
})();
