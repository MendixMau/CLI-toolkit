// ham-phone-nav.js — HAM UI starter kit (project-bin/ui-kit, installed into theme/web/js by bin/ui-kit.sh).
// At phone width (< 768 px) the app layout's sidebar starts CLOSED and closes again after a menu choice. The layout
// keeps ShrinkContentInitiallyOpen so desktop shows labels; Atlas has no per-width initial state, so the layout's own
// toggle is clicked once after load (keeps the client's state consistent; CSS alone cannot tell "opened at load" from
// "opened by the user"). Field: pr-lean2 LOOK L-02/L-24/L-25 (2026-12-15); same defect in 6 more builds.
(function () {
  if (window.innerWidth >= 768) return;
  function toggle() { return document.querySelector('.mx-scrollcontainer-toggleable .toggle-btn, .region-topbar .toggle-btn, button.toggle-btn, .mx-name-sidebarToggle3'); }
  function isOpen() { return !!document.querySelector('.mx-scrollcontainer-open'); }
  var closedOnce = false;
  var obs = new MutationObserver(function () {
    if (!closedOnce && isOpen() && toggle()) { closedOnce = true; toggle().click(); setTimeout(function () { obs.disconnect(); }, 1500); }
  });
  obs.observe(document.documentElement, { subtree: true, childList: true, attributes: true, attributeFilter: ['class'] });
  document.addEventListener('click', function (e) {
    var a = e.target.closest && e.target.closest('.region-sidebar a, .region-sidebar [role="menuitem"]');
    if (a && isOpen() && toggle()) setTimeout(function () { if (isOpen()) toggle().click(); }, 300);
  }, true);
})();
