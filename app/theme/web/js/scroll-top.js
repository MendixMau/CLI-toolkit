/* A new page starts at its top. The layout keeps one scrolling region for all pages, so without this a page
   that is opened from a row far down starts half way. Only a change of address counts; windows do not have one. */
(function () {
    var last = location.pathname;
    function top() {
        if (location.pathname === last) { return; }
        last = location.pathname;
        [0, 150, 400].forEach(function (ms) {
            setTimeout(function () {
                var region = document.querySelector(".region-content");
                if (region) { region.scrollTop = 0; }
            }, ms);
        });
    }
    ["pushState", "replaceState"].forEach(function (name) {
        var original = history[name];
        history[name] = function () { var r = original.apply(this, arguments); top(); return r; };
    });
}());
