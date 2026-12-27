/* Marks the menu item of the page that is open, also right after signing in, after a refresh and on a record page. */
(function () {
    var list = { "establishment-detail": "establishment-overview", "inspection-detail": "inspection-overview", "sample-detail": "inspection-overview",
        "action-detail": "action-overview", "penalty-detail": "penalty-overview", "checklist-detail": "checklist-overview",
        "holiday-overview": "admin-home", "contact-link-overview": "admin-home", "settings-view": "admin-home", "contact-inspection": "contact-home" };
    function mark() {
        var links = document.querySelectorAll(".region-topbar .mx-navbar-item > a, .region-sidebar .mx-navigationtree a");
        if (!links.length) { return; }
        var page = (/\/p\/([^/?#]+)/.exec(location.pathname) || [])[1], first = {};
        page = list[page] || page;
        if (page === "action-overview" && !document.querySelector('.region-topbar .mx-navbar-item > a[href$="/p/action-overview"]')) { page = "contact-home"; }
        links.forEach(function (a) {
            var bar = a.closest(".region-topbar") ? "top" : "side", href = a.getAttribute("href") || "";
            var here = page ? href.split("/p/")[1] === page : !first[bar];   /* no page in the address: the home page, first in the menu */
            first[bar] = true;
            if (a.classList.contains("sp-here") !== here) { a.classList.toggle("sp-here", here); }
            if (here && a.getAttribute("aria-current") !== "page") { a.setAttribute("aria-current", "page"); }
            if (!here && a.hasAttribute("aria-current")) { a.removeAttribute("aria-current"); }
        });
    }
    var wait = 0;
    new MutationObserver(function () { if (!wait) { wait = setTimeout(function () { wait = 0; mark(); }, 60); } })
        .observe(document.documentElement, { subtree: true, childList: true });
}());

/* The first tap on the menu button of a page that was just loaded does nothing in this client: it only starts the side
   bar. When the button's state did not change after a tap, tap once more for the user. */
document.addEventListener("click", function (e) {
    var b = e.isTrusted && e.target.closest && e.target.closest(".toggle-btn");
    if (!b) { return; }
    var before = b.getAttribute("aria-expanded");
    setTimeout(function () { if (b.isConnected && b.getAttribute("aria-expanded") === before) { b.click(); } }, 120);
}, true);
