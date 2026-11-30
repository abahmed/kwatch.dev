// Copy buttons: [data-copy="<id of the code element>"]. Hidden without JS.
(function () {
  function select(el) {
    var r = document.createRange();
    r.selectNodeContents(el);
    var s = window.getSelection();
    s.removeAllRanges();
    s.addRange(r);
  }
  function legacy(text, el) {
    var ok = false;
    try { select(el); ok = document.execCommand('copy'); } catch (_) {}
    return ok;
  }
  document.querySelectorAll('[data-copy]').forEach(function (b) {
    b.hidden = false;
    var el = document.getElementById(b.getAttribute('data-copy'));
    var status = b.parentNode.querySelector('[data-copy-status]');
    var label = b.getAttribute('data-label') || 'Copy';
    var timer;
    function done(ok) {
      b.classList.toggle('is-copied', ok);
      b.classList.toggle('is-failed', !ok);
      b.setAttribute('aria-label', ok ? 'Copied' : 'Copy failed');
      if (status) status.textContent = ok ? 'Copied' : 'Copy failed. Press Ctrl or Cmd and C to copy the selected text.';
      if (!ok && el) select(el);
      clearTimeout(timer);
      timer = setTimeout(function () { b.classList.remove('is-copied', 'is-failed'); b.setAttribute('aria-label', label); if (status) status.textContent = ''; }, 2000);
    }
    b.addEventListener('click', function () {
      if (!el) return;
      var text = el.textContent.trim();
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(text).then(function () { done(true); }, function () { done(legacy(text, el)); });
      } else {
        done(legacy(text, el));
      }
    });
  });
})();
