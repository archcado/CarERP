(() => {
  const LEAVE_DURATION = 0;
  const EASING_CLASS = "is-ready";
  const LEAVING_CLASS = "is-leaving";
  const BASE_CLASS = "erp-page-transition-target";
  const reducedMotionQuery = window.matchMedia(
    "(prefers-reduced-motion: reduce)",
  );

  function prefersReducedMotion() {
    return reducedMotionQuery.matches;
  }

  function getTransitionTarget() {
    return (
      document.querySelector("[data-page-transition]") ||
      document.querySelector(".erp-page-container") ||
      document.querySelector("main")
    );
  }

  function isInternalNavigation(link, event) {
    if (!link || !link.href) return false;

    if (
      event.ctrlKey ||
      event.metaKey ||
      event.shiftKey ||
      event.altKey ||
      event.button !== 0
    ) {
      return false;
    }

    if (link.target === "_blank" || link.hasAttribute("download")) {
      return false;
    }

    const href = link.getAttribute("href") || "";

    if (
      href.startsWith("#") ||
      href.startsWith("mailto:") ||
      href.startsWith("tel:") ||
      href.startsWith("javascript:")
    ) {
      return false;
    }

    const targetUrl = new URL(link.href, window.location.href);
    return targetUrl.origin === window.location.origin;
  }

  function markReady() {
    const target = getTransitionTarget();
    if (!target) return;

    target.classList.add(BASE_CLASS);
    target.classList.remove(LEAVING_CLASS);

    if (prefersReducedMotion()) {
      target.classList.add(EASING_CLASS);
      return;
    }

    requestAnimationFrame(() => {
      requestAnimationFrame(() => {
        target.classList.add(EASING_CLASS);
      });
    });
  }

  document.addEventListener("DOMContentLoaded", () => {
    markReady();
  });

  document.addEventListener("click", (event) => {
    const link = event.target.closest("a");
    if (!isInternalNavigation(link, event)) {
      return;
    }

    const currentUrl = new URL(window.location.href);
    const targetUrl = new URL(link.href, window.location.href);

    if (
      currentUrl.pathname === targetUrl.pathname &&
      currentUrl.search === targetUrl.search &&
      targetUrl.hash
    ) {
      return;
    }

    if (prefersReducedMotion()) {
      return;
    }

    const target = getTransitionTarget();
    if (!target || target.classList.contains(LEAVING_CLASS)) {
      return;
    }

    if (LEAVE_DURATION <= 0) {
      return;
    }

    event.preventDefault();
    target.classList.remove(EASING_CLASS);
    target.classList.add(LEAVING_CLASS);

    window.setTimeout(() => {
      window.location.assign(targetUrl.href);
    }, LEAVE_DURATION);
  });

  window.addEventListener("pageshow", () => {
    markReady();
  });
})();
