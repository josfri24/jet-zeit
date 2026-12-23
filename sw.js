/* Jet-Zeit – Offline-Speicher (Service Worker), Stand 21.12.2026
   Ziel: Jet-Zeit startet IMMER – auch ohne Internet oder bei schwachem/hängendem Mobilnetz.
   - Programmseite: die neue Version wird nur verwendet, wenn sie innerhalb von 3 Sekunden
     VOLLSTÄNDIG geladen ist (endet mit </html>). Sonst startet sofort die gespeicherte Version;
     der Download läuft im Hintergrund weiter und wird beim nächsten Start verwendet.
   - Halb geladene oder fremde Seiten (z. B. Anmeldeseiten von Hotspots) werden nie gespeichert.
   - Symbole/Manifest: aus dem Speicher, im Hintergrund aktualisiert.
   Für Updates genügt es weiterhin, die neue index.html hochzuladen – diese Datei bleibt unverändert. */
const CACHE = 'jetzeit-app';
const FILES = ['./', './index.html', './manifest.webmanifest', './icon-192.png', './icon-512.png', './icon-maskable-512.png', './apple-touch-icon.png'];
const WARTEN_MIT_SPEICHER = 3000;   // ms: so lange darf die neue Version laden, wenn eine gespeicherte da ist
const WARTEN_OHNE_SPEICHER = 60000; // ms: erster Start ohne gespeicherte Version

self.addEventListener('install', e => {
  // Einzeln laden: scheitert eine Datei (schlechtes Netz), bleibt der Rest und die alte Kopie erhalten.
  e.waitUntil(caches.open(CACHE).then(c => Promise.all(FILES.map(f =>
    ladeKomplett(new Request(f, { cache: 'no-store' }), WARTEN_OHNE_SPEICHER, f.endsWith('.html') || f === './')
      .then(res => c.put(f, res)).catch(() => { })
  ))).then(() => self.skipWaiting()));
});

self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});

/* Lädt eine Datei VOLLSTÄNDIG (inkl. Inhalt), mit Zeitlimit für den ganzen Download.
   Bei HTML wird geprüft, ob die Seite komplett ist. Liefert eine fertige Response oder wirft. */
async function ladeKomplett(req, ms, istHtml) {
  const ctl = new AbortController();
  const t = setTimeout(() => ctl.abort(), ms);
  try {
    const res = await fetch(req, { cache: 'no-store', signal: ctl.signal, redirect: 'follow' });
    if (!res.ok) throw new Error('HTTP ' + res.status);
    if (new URL(res.url || req.url).origin !== location.origin) throw new Error('fremde Adresse');
    const buf = await res.arrayBuffer();
    if (istHtml) {
      const ende = new TextDecoder().decode(buf.slice(Math.max(0, buf.byteLength - 64))).trim().toLowerCase();
      const anfang = new TextDecoder().decode(buf.slice(0, 2048));
      if (!ende.endsWith('</html>') || anfang.indexOf('Jet-Zeit') < 0) throw new Error('unvollständig');
    }
    const h = new Headers(res.headers);
    h.delete('content-length'); h.delete('content-encoding');
    return new Response(buf, { status: 200, statusText: 'OK', headers: h });
  } finally { clearTimeout(t); }
}

self.addEventListener('fetch', e => {
  const r = e.request;
  if (r.method !== 'GET' || new URL(r.url).origin !== location.origin) return;
  const istSeite = r.mode === 'navigate' || /\/(index\.html)?(\?.*)?$/.test(new URL(r.url).pathname + new URL(r.url).search);
  // Hintergrund-Download sofort (synchron) anmelden – iPhone/Safari verlangt das
  let fertig; const hinten = new Promise(ok => fertig = ok);
  e.waitUntil(hinten);
  e.respondWith(antwort(r, istSeite, fertig).catch(async err => {
    // Notfall: irgendein Fehler → gespeicherte Seite statt weißem Bildschirm
    fertig();
    const c = await caches.open(CACHE);
    const m = await c.match(r, { ignoreSearch: true }) || (istSeite ? (await c.match('./index.html') || await c.match('./')) : null);
    if (m) return m;
    return fetch(r);
  }));
});

async function antwort(r, istSeite, fertig) {
  const c = await caches.open(CACHE);
  const gespeichert = await c.match(r, { ignoreSearch: true }) || (istSeite ? (await c.match('./index.html') || await c.match('./')) : null);

  // Neue Version laden (läuft weiter, auch wenn schon die gespeicherte Version angezeigt wird)
  const neu = ladeKomplett(r.url, gespeichert ? 60000 : WARTEN_OHNE_SPEICHER, istSeite).then(async res => {
    await c.put(r.url.split('?')[0], res.clone());
    if (istSeite) { await c.put('./index.html', res.clone()); await c.put('./', res.clone()); }
    return res;
  });
  neu.then(fertig, fertig);

  if (!gespeichert) return neu; // allererster Start: auf das Netz warten
  if (!istSeite) return gespeichert; // Symbole/Manifest sofort aus dem Speicher

  // Programmseite: neue Version nur, wenn sie rasch komplett da ist – sonst gespeicherte Version
  const zeit = new Promise(ok => setTimeout(() => ok(null), WARTEN_MIT_SPEICHER));
  const sieger = await Promise.race([neu.catch(() => null), zeit]);
  return sieger || gespeichert;
}
