// The writable live filesystem uses RAM. Keep Firefox's memory cache,
// but don't also fill the disposable filesystem with the HTTP disk cache.
pref("browser.cache.disk.enable", false);
