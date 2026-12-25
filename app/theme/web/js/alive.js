// Tells the server that this page is open (platform.util.Seats): at once, before the app asks for a session, then every
// 4 seconds. The sign-in page gives its own visitor session back, because signing in needs a seat.
// A visitor whose session made room for someone else comes back to the page he was on, with the comment he was writing.
(function () {
  var login = document.currentScript && document.currentScript.getAttribute('data-login'), active = true, first = true, store = window.sessionStorage;
  var FIELDS = ['commentNameInput', 'commentEmailInput', 'commentUrlInput', 'commentTextInput'];
  function url() {
    var a = active, f = first; active = first = false;  // first: this page needs a seat; active: somebody types or clicks
    return '/alive/?' + (login ? 'login=1' : document.visibilityState === 'hidden' ? 'hidden=1' : 'open=1') + (a ? '&active=1' : '') + (f ? '&first=1' : '');
  }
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
  if (login) { save('fw-place', null); save('fw-ended', null); }  // from here on the visitor goes where he wants, not back
  var place = read('fw-place'), ended = read('fw-ended'), back = read('fw-back');
  try { var x = new XMLHttpRequest(); x.open('GET', url(), false); x.send(); ended = ended || x.getResponseHeader('X-Seat') === 'ended'; if (login && x.getResponseHeader('X-Seat') === 'ok') document.getElementById('signedInNote').hidden = false; } catch (e) { /* the app reports a server that is away */ }
  save('fw-ended', null); save('fw-back', null);
  var leaving = ended && place && !login && !back && /^\/(index\.html)?$/.test(location.pathname) && location.hash.indexOf('#/') !== 0;  // a link opened by its address loads as /#/page and finds its way itself
  if (leaving) goBack(place.path);
  if (back && place && place.draft && Object.keys(place.draft).length) restore(place.draft);
  function beat() {
    if (!read('fw-ended') && !leaving) remember();
    fetch(url(), { cache: 'no-store', credentials: login ? 'omit' : 'same-origin' }).then(function (r) { if (login) return; if (seat(r) === 'ended') save('fw-ended', true); else if (seat(r) === 'ok' && !leaving) save('fw-ended', null); }).catch(function () {});
  }
  // no seat and no page: somebody else was quicker. Ask again, six times at most.
  function again() {
    if (document.querySelector('.mx-page')) { save('fw-tries', null); return; }
    fetch('/alive/?open=1', { cache: 'no-store', credentials: 'same-origin' }).then(function (r) {
      var n = read('fw-tries') || 0; if (seat(r) === 'ok' || n >= 6) { setTimeout(again, 3000); return; } save('fw-tries', n + 1); location.reload();
    }).catch(function () {});
  }
  if (!login) setTimeout(again, 2000 + Math.random() * 2500);
  // the seat is made at the moment somebody signs in, not when the page was opened
  function ask() { try { var y = new XMLHttpRequest(); y.open('GET', '/alive/?login=1&active=1', false); y.send(); } catch (e) { /* the sign-in itself reports it */ } }
  if (login) { document.addEventListener('pointerdown', function (e) { if (e.target.closest && e.target.closest('#loginButton')) ask(); }, true); document.addEventListener('keydown', function (e) { if (e.key === 'Enter') ask(); }, true); }
  setInterval(beat, 4000);
  document.addEventListener('visibilitychange', beat);
  ['pointerdown', 'keydown'].forEach(function (e) { document.addEventListener(e, function () { active = true; if (!read('fw-ended') && !leaving) setTimeout(remember, 0); }, true); });
})();
