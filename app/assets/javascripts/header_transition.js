// Public header transition: hide compact navbar while top hero logo is visible.
(function() {
  function setHeroState(visible) {
    document.body.classList.toggle("hero-visible", visible);
  }

  function initializeHeaderTransition() {
    var hero = document.getElementById("top-logo-hero");
    var navbar = document.querySelector(".site-navbar");

    if (!hero || !navbar) {
      setHeroState(false);
      return;
    }

    if (window.__thinginoHeaderObserver) {
      window.__thinginoHeaderObserver.disconnect();
      window.__thinginoHeaderObserver = null;
    }

    if ("IntersectionObserver" in window) {
      var observer = new IntersectionObserver(function(entries) {
        var entry = entries[0];
        setHeroState(entry.isIntersecting);
      }, { threshold: 0.12 });

      observer.observe(hero);
      window.__thinginoHeaderObserver = observer;
      return;
    }

    var onScroll = function() {
      setHeroState(window.scrollY < hero.offsetHeight * 0.6);
    };

    window.removeEventListener("scroll", window.__thinginoHeaderScrollFallback);
    window.__thinginoHeaderScrollFallback = onScroll;
    window.addEventListener("scroll", onScroll, { passive: true });
    onScroll();
  }

  document.addEventListener("turbo:load", initializeHeaderTransition);
  document.addEventListener("DOMContentLoaded", initializeHeaderTransition);
})();
