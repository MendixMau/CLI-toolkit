// Marks the menu item of the open page. The platform marks an item only after it is clicked, so the first page after
// sign-in, and a detail page opened from a list, would show none.
(function () {
  var parent = { "Establishment": "Establishments", "Inspection": "Inspections", "Sample": "Inspections", "Corrective action": "Corrective actions", "Penalty": "Penalties", "Checklist versions": "Checklists", "Checklist version": "Checklists", "Inspection result": "My establishments" };
  function mark() {
    var page = document.title.replace(/^.* - /, ''), title = parent[page] || page;
    document.querySelectorAll(".region-sidebar .mx-navigationtree a").forEach(function (a) {
      if ((a.getAttribute("title") || a.textContent).trim() === title) { if (a.getAttribute("aria-current") !== "page") a.setAttribute("aria-current", "page"); }
      else if (a.hasAttribute("aria-current")) a.removeAttribute("aria-current");
    });
  }
  function dash() { // a value that is not there yet shows a dash; the platform renders it as a blank
    document.querySelectorAll(".sp-value").forEach(function (v) { v.toggleAttribute("data-empty", !v.textContent.replace(/\u00a0/g, " ").trim()); });
  }
  new MutationObserver(function () { mark(); dash(); }).observe(document.documentElement, { childList: true, characterData: true, subtree: true });
})();
