// Plan accordingly offline cache.
// The page (index.html): the newest version from the network if it arrives complete within 3 s; otherwise
// (bad signal, metro, offline) the saved copy opens right away and the download carries on in the background,
// so the new version is there on the next open. A page that arrives cut off is never used or saved.
// Icons and the manifest are served from cache and refreshed in the background.
const CACHE = 'pa-v3';
const SHELL = ['./', './index.html', './manifest.webmanifest', './icon-180.png', './icon-192.png', './icon-512.png'];

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(SHELL.map((u) => new Request(u, { cache: 'reload' })))).then(() => self.skipWaiting()));
});

self.addEventListener('activate', (e) => {
  e.waitUntil(caches.keys().then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim()));
});

const html = (txt) => new Response(txt, { headers: { 'Content-Type': 'text/html; charset=utf-8' } });

self.addEventListener('fetch', (e) => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin) return; // other sites go straight to the network
  const isPage = e.request.mode === 'navigate' || url.pathname.endsWith('/') || url.pathname.endsWith('.html');
  if (isPage) {
    // download the whole page; only a complete one counts (it must end with </html>)
    const net = fetch(e.request, { cache: 'no-store' }).then(async (res) => {
      if (!res.ok) throw new Error('HTTP ' + res.status);
      const txt = await res.text();
      if (!/<\/html>\s*$/i.test(txt)) throw new Error('cut off');
      const c = await caches.open(CACHE);
      await Promise.all([c.put(e.request, html(txt)), c.put('./index.html', html(txt))]);
      return txt;
    });
    e.waitUntil(net.catch(() => {})); // keep downloading after the saved copy was shown
    e.respondWith((async () => {
      const saved = (await caches.match(e.request)) || (await caches.match('./index.html'));
      if (!saved) return net.then(html, () => fetch(e.request)); // first visit: nothing saved yet
      const slow = new Promise((res) => setTimeout(() => res(null), 3000));
      const txt = await Promise.race([net.catch(() => null), slow]);
      return txt ? html(txt) : saved;
    })());
    return;
  }
  e.respondWith(
    caches.match(e.request).then((hit) => {
      const net = fetch(e.request).then((res) => {
        if (res.ok) { const copy = res.clone(); caches.open(CACHE).then((c) => c.put(e.request, copy)); }
        return res;
      }).catch(() => hit);
      return hit || net;
    })
  );
});
