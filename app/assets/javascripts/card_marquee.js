// Overflow-aware marquee for long card titles and subtitles.
(function() {
  var resizeTimer = null;

  function measureMarquee(element) {
    var content = element.querySelector(".card-marquee__content");
    if (!content) return;

    element.classList.remove("card-marquee--overflowing");
    element.style.removeProperty("--card-marquee-distance");
    element.style.removeProperty("--card-marquee-duration");

    var overflow = Math.ceil(content.scrollWidth - element.clientWidth);
    if (overflow <= 0) return;

    element.classList.add("card-marquee--overflowing");
    element.style.setProperty("--card-marquee-distance", overflow + "px");
    element.style.setProperty("--card-marquee-duration", Math.max(4, Math.min(12, (overflow / 28) + 3)) + "s");
  }

  function refreshMarquees(root) {
    var scope = root || document;
    scope.querySelectorAll(".card-marquee").forEach(measureMarquee);
  }

  function scheduleRefresh(root) {
    window.requestAnimationFrame(function() {
      refreshMarquees(root);
    });
  }

  function onResize() {
    if (resizeTimer) window.clearTimeout(resizeTimer);
    resizeTimer = window.setTimeout(function() {
      refreshMarquees(document);
      resizeTimer = null;
    }, 100);
  }

  document.addEventListener("DOMContentLoaded", function() {
    refreshMarquees(document);
  });

  window.addEventListener("load", function() {
    refreshMarquees(document);
  });

  window.addEventListener("resize", onResize);

  document.addEventListener("cameraCards:updated", function(event) {
    scheduleRefresh(event.detail && event.detail.container ? event.detail.container : document);
  });
})();
