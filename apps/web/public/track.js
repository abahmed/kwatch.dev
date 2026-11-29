// Anonymous counts: one same-origin POST per click on an element with
// data-event. No cookie, no identifier, no body.
document.addEventListener('click', function (e) {
  var el = e.target instanceof Element ? e.target.closest('[data-event]') : null;
  if (!el || !navigator.sendBeacon) return;
  try { navigator.sendBeacon('/t/' + encodeURIComponent(el.getAttribute('data-event'))); } catch (_) {}
});
