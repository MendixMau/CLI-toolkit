"""measure-check.py <stock measure.json> <kit measure.json> — the U7 assertions of tests/wave2/test-ui-kit.sh.
Both files are captured by field-shots.js (CAPTURE.md). The stock arm is the positive control: each probe must SEE the
defect there, or a kit-arm zero proves nothing. Prints one 'ok   <name>' or 'FAIL <name>' line per check."""
import json
import sys

st, kt = (json.load(open(p)) for p in sys.argv[1:3])
k1440 = kt["01-requests-1440"]


def c(name, cond):
    print(("ok   " if cond else "FAIL ") + name)


c("U7 stock 390: grid cells cut (positive control)", st["04-requests-390"]["cellsEllipsed"] == st["04-requests-390"]["cells"] > 0)
c("U7 stock 390: sidebar stays open after a menu tap (positive control)", st["07-after-menu-tap-390"]["sidebarPx"] > 0)
c("U7 stock: no user, no badges, template tab title (positive control)",
  st["01-requests-1440"]["userName"] is None and st["01-requests-1440"]["badges"] == 0
  and st["01-requests-1440"]["tabTitle"].startswith("Mendix"))
c("U7 kit: 0 cut cells at every width", all(v["cellsEllipsed"] == 0 for v in kt.values()))
c("U7 kit 390: sidebar closed on the list page and after a menu tap",
  kt["04-requests-390"]["sidebarPx"] == 0 and kt["07-after-menu-tap-390"]["sidebarPx"] == 0)
c("U7 kit 390: the user can still open it", kt["06-sidebar-opened-390"]["sidebarPx"] >= 200)
c("U7 kit desktop: sidebar with labels", k1440["sidebarPx"] >= 200)
c("U7 kit: user, Sign out, title in the theme contrast colour",
  k1440["userName"] == "demo_anna" and k1440["signOutVisible"] and k1440["brandColour"] == k1440["userColour"])
c("U7 kit: 9 badges in 5 colours", k1440["badges"] == 9 and k1440["badgeColours"] == 5)
c("U7 kit: an icon on all 4 menu items", k1440["menuIcons"] == 4)
c("U7 kit: the page never scrolls sideways", not any(v["pageScrollsSideways"] for v in kt.values()))
