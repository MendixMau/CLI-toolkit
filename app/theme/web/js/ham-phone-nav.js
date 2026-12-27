// ham-phone-nav.js — HAM UI starter kit (project-bin/ui-kit, installed into theme/web/js by bin/ui-kit.sh).
// At phone width (< 768 px) the app layout's sidebar starts CLOSED and closes again after a menu choice (a
// tap on a menu GROUP only opens or closes its submenu, so the sidebar stays open for the next tap). The layout
// keeps ShrinkContentInitiallyOpen so desktop shows labels; Atlas has no per-width initial state, so the layout's own
// toggle is clicked once after load (keeps the client's state consistent; CSS alone cannot tell "opened at load" from
// "opened by the user"). Field: pr-lean2 LOOK L-02/L-24/L-25 (2026-12-15); same defect in 6 more builds.
// At 768 px and up it keeps an open sidebar open on Escape. The Mendix client (ScrollContainer.js, 11.18) closes it from
// a keydown listener on document at any width unless a modal popup is open, and a second Escape does not bring it back.

// Escape at desktop width. The key itself is never stopped: popups, dropdowns and date pickers listen for it on document
// as well. Capture on window notes which sidebars are open; the bubble on window runs after the client's listener, and a
// sidebar that just closed is opened again with its own toggle, in the same task, so nothing is painted in between.
// The client's button focuses itself on click: that call is shadowed, so an input being edited keeps the focus.
// Only the "shrink" mode (the kit's layout): a push or slide sidebar covers the page, and there Escape must close it.
(function () {
  var open = [];
  function closed(id) { var r = document.getElementById(id); return !!r && !r.parentElement.classList.contains('mx-scrollcontainer-open'); }
  window.addEventListener('keydown', function (e) {
    open = [];
    if (e.key !== 'Escape' || window.innerWidth < 768) return;
    document.querySelectorAll('.mx-scrollcontainer-open.mx-scrollcontainer-shrink > .mx-scrollcontainer-toggleable[id]')
      .forEach(function (r) { open.push(r.id); });
  }, true);
  window.addEventListener('keydown', function (e) {
    if (e.key !== 'Escape') return;
    open.forEach(function (id) {
      var t = document.querySelector('[aria-controls="' + id + '"]') || document.querySelector('.region-topbar .toggle-btn');
      if (!t || !closed(id)) return;
      t.focus = function () {};
      try { t.click(); } finally { delete t.focus; }
    });
    open = [];
  });
})();

(function () {
  if (window.innerWidth >= 768) return;
  function toggle() { return document.querySelector('.mx-scrollcontainer-toggleable .toggle-btn, .region-topbar .toggle-btn, button.toggle-btn, .mx-name-sidebarToggle3'); }
  function isOpen() { return !!document.querySelector('.mx-scrollcontainer-open'); }
  var closedOnce = false;
  var obs = new MutationObserver(function () {
    if (!closedOnce && isOpen() && toggle()) { closedOnce = true; toggle().click(); setTimeout(function () { obs.disconnect(); }, 1500); }
  });
  obs.observe(document.documentElement, { subtree: true, childList: true, attributes: true, attributeFilter: ['class'] });
  // A group carries aria-expanded (NavigationTree.js, MenuBar.js, 11.18); the classes on its li are the fallback.
  function isGroup(a) { return a.hasAttribute('aria-expanded') || a.parentElement.matches('.mx-navigationtree-has-items, .dropdown'); }
  document.addEventListener('click', function (e) {
    var a = e.target.closest && e.target.closest('.region-sidebar a, .region-sidebar [role="menuitem"]');
    if (a && !isGroup(a) && isOpen() && toggle()) setTimeout(function () { if (isOpen()) toggle().click(); }, 300);
  }, true);
})();
