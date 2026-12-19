// Runs before first paint so the wrong theme never flashes.
(function () {
  try {
    var s = JSON.parse(localStorage.getItem('cb.prefs') || '{}');
    var dark = s.theme === 'dark' || ((!s.theme || s.theme === 'system') && matchMedia('(prefers-color-scheme: dark)').matches);
    document.documentElement.dataset.theme = dark ? 'dark' : 'light';
    if (s.simple) document.documentElement.dataset.simple = 'true';
  } catch {
    document.documentElement.dataset.theme = 'light';
  }
})();
