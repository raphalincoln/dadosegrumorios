// Service Worker — Grimório do Aventureiro
// Cache offline: pré-cacheia o essencial e guarda em runtime tudo que for buscado
// (JSONs de livro, fontes, ícones). Após a primeira visita online, o jogo roda offline.

const CACHE = 'grimorio-v5';

// Arquivos essenciais do app (ajuste os nomes se renomear algo)
const PRECACHE = [
  './',
  './index.html',
  './jogo-aventureiro.html',
  './manifest.json',
  './livros/manifesto.json',
  './capas/feiticeiro-montanha-fogo.jpg',
  './fonts/fonts.css',
  './fonts/cinzel-500.woff2',
  './fonts/cinzel-600.woff2',
  './fonts/cinzel-decorative-700.woff2',
  './fonts/cinzel-decorative-900.woff2',
  './fonts/eb-garamond-400.woff2',
  './fonts/eb-garamond-500.woff2',
  './fonts/eb-garamond-600.woff2',
  './fonts/eb-garamond-italic-400.woff2',
  './fonts/jetbrains-mono-500.woff2',
  './fonts/jetbrains-mono-700.woff2'
];

self.addEventListener('install', event => {
  event.waitUntil(
    caches.open(CACHE).then(cache =>
      // addAll falha se algum recurso 404; usamos add individual tolerante
      Promise.allSettled(PRECACHE.map(url => cache.add(url)))
    ).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', event => {
  event.waitUntil(
    caches.keys().then(keys =>
      Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)))
    ).then(() => self.clients.claim())
  );
});

// Estratégia: network-first para navegação/JSON (conteúdo atualizado quando online),
// caindo para cache quando offline; cache-first para demais assets (fontes, ícones).
self.addEventListener('fetch', event => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);
  const isJSON = url.pathname.endsWith('.json');
  const isDoc = req.mode === 'navigate' || req.destination === 'document';

  if (isDoc || isJSON) {
    // network-first
    event.respondWith(
      fetch(req).then(resp => {
        const copy = resp.clone();
        caches.open(CACHE).then(c => c.put(req, copy));
        return resp;
      }).catch(() => caches.match(req).then(hit => hit || caches.match('./index.html')))
    );
  } else {
    // cache-first (fontes, ícones, imagens)
    event.respondWith(
      caches.match(req).then(hit => hit || fetch(req).then(resp => {
        const copy = resp.clone();
        caches.open(CACHE).then(c => c.put(req, copy));
        return resp;
      }).catch(() => hit))
    );
  }
});
