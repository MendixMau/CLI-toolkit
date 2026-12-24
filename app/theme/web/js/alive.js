// Tells the server that this page is open (platform.util.Seats): at once, before the app asks for a session, then every
// 4 seconds. The sign-in page gives its own visitor session back, because signing in needs a seat.
// A visitor whose session made room for someone else comes back to the page he was on, with the comment he was writing.
(function () {
  var login = document.currentScript && document.currentScript.getAttribute('data-login'), active = true, store = window.sessionStorage;
  var FIELDS = ['commentNameInput', 'commentEmailInput', 'commentUrlInput', 'commentTextInput'];
  function url() { var a = active; active = false; return '/alive/?' + (login ? 'login=1' : document.visibilityState === 'hidden' ? 'hidden=1' : a ? 'active=1' : 'open=1'); }
  function read(k) { try { return JSON.parse(store.getItem(k)); } catch (e) { return null; } }
  function save(k, v) { try { if (v === null) store.removeItem(k); else store.setItem(k, JSON.stringify(v)); } catch (e) { /* no storage: nothing to come back to */ } }
  function field(n) { return document.querySelector('.mx-name-' + n + ' input, .mx-name-' + n + ' textarea'); }
  function remember() {
    if (login || location.pathname.indexOf('/p/') !== 0) return;
    var d = {}; FIELDS.forEach(function (n) { var f = field(n); if (f && f.value) d[n] = f.value; }); save('fw-place', { path: location.pathname, draft: d });
  }
  function restore(draft) {
    var tries = 0, t = setInterval(function () {
      if (++tries > 60 || field('commentTextInput')) clearInterval(t);
      if (!field('commentTextInput')) return;
      FIELDS.forEach(function (n) {
        var f = field(n); if (!f || !draft[n] || f.value) return;
        Object.getOwnPropertyDescriptor(Object.getPrototypeOf(f), 'value').set.call(f, draft[n]); f.dispatchEvent(new Event('input', { bubbles: true })); f.focus(); f.blur();
      });
    }, 250);
  }
  function seat(r) { return r.headers.get('X-Seat'); }
  // the browser is at the root address, where the app asks for a new session; once it has one, back to the page
  function goBack(path) {
    var tries = 0, t = setInterval(function () {
      if (++tries > 40) { clearInterval(t); return; }
      fetch('/alive/?open=1', { cache: 'no-store', credentials: 'same-origin' }).then(function (r) { if (seat(r) === 'ok' && t) { clearInterval(t); t = 0; save('fw-back', true); location.replace(path); } }).catch(function () {});
    }, 300);
  }
  var place = read('fw-place'), ended = read('fw-ended'), back = read('fw-back');
  try { var x = new XMLHttpRequest(); x.open('GET', url(), false); x.send(); ended = ended || x.getResponseHeader('X-Seat') === 'ended'; } catch (e) { /* the app reports a server that is away */ }
  save('fw-ended', null); save('fw-back', null);
  if (ended && !login && !back && location.pathname.indexOf('/p/') === 0) {  // the app will go to the root for a new session: come back to this address
    if (!place || place.path !== location.pathname) save('fw-place', place = { path: location.pathname, draft: {} });
    save('fw-ended', true);
  }
  var leaving = ended && place && !login && !back && location.pathname !== place.path && /^\/(index\.html)?$/.test(location.pathname);
  if (leaving) goBack(place.path);
  if (back && place && place.draft && Object.keys(place.draft).length) restore(place.draft);
  function beat() {
    if (!read('fw-ended') && !leaving) remember();
    fetch(url(), { cache: 'no-store', credentials: 'same-origin' }).then(function (r) { if (seat(r) === 'ended') save('fw-ended', true); else if (seat(r) === 'ok' && !leaving) save('fw-ended', null); }).catch(function () {});
  }
  setInterval(beat, 4000);
  document.addEventListener('visibilitychange', beat);
  ['pointerdown', 'keydown'].forEach(function (e) { document.addEventListener(e, function () { active = true; if (!read('fw-ended') && !leaving) setTimeout(remember, 0); }, true); });
})();
