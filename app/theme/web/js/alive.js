// Tells the server that this page is open (platform.util.Seats): at once, before the app asks for a session, then every
// 4 seconds. The sign-in page gives its own visitor session back, because signing in needs a seat.
(function () {
  var login = document.currentScript && document.currentScript.getAttribute('data-login');
  function url() { return '/alive/?' + (login ? 'login=1' : document.visibilityState === 'hidden' ? 'hidden=1' : 'open=1'); }
  try { var x = new XMLHttpRequest(); x.open('GET', url(), false); x.send(); } catch (e) { /* the app reports a server that is away */ }
  function beat() { fetch(url(), { cache: 'no-store', credentials: 'same-origin' }).catch(function () {}); }
  setInterval(beat, 4000);
  document.addEventListener('visibilitychange', beat);
})();
