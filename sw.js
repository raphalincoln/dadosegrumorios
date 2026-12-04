// Service Worker — Grimório do Aventureiro
// Cache offline: pré-cacheia o essencial e guarda em runtime tudo que for buscado
// (JSONs de livro, fontes, ícones). Após a primeira visita online, o jogo roda offline.

const CACHE = 'grimorio-v6';

// Arquivos essenciais do app (ajuste os nomes se renomear algo).
// livros/manifesto.json saiu daqui: o catálogo agora vem da tabela `livros`
// no Supabase (ver index.html/jogo-aventureiro.html), não existe mais como
// arquivo estático local.
const PRECACHE = [
  './',
  './index.html',
  './jogo-aventureiro.html',
  './admin.html',
  './manifest.json',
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

// Estratégia: network-first para navegação/JSON/dados de livro do Supabase
// (conteúdo atualizado quando online), caindo para cache quando offline;
// cache-first para demais assets (fontes, ícones). Dados de USUÁRIO no
// Supabase (aventuras, profiles, auth, RPCs) nunca são interceptados —
// sempre vão direto pra rede, sem cache, para não servir estado desatualizado
// nem vazar dado de uma sessão pra outra no mesmo dispositivo.
self.addEventListener('fetch', event => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);
  const isJSON = url.pathname.endsWith('.json');
  const isDoc = req.mode === 'navigate' || req.destination === 'document';

  const isSupabase = url.hostname.endsWith('.supabase.co');
  // Storage (capas/JSONs de livro) e o catálogo (`livros`) não são dados
  // sensíveis — já eram servidos estáticos e públicos antes da migração —
  // então cacheamos como qualquer outro conteúdo de livro.
  const isSupabaseCacheable = isSupabase && (
    url.pathname.startsWith('/storage/v1/object/public/') ||
    url.pathname.startsWith('/rest/v1/livros')
  );
  const isSupabaseUsuario = isSupabase && !isSupabaseCacheable;

  if (isSupabaseUsuario) {
    return; // não intercepta: sempre rede, nunca cache
  }

  if (isDoc || isJSON || isSupabaseCacheable) {
    // network-first. Só guarda respostas boas, para um erro do servidor não
    // sobrescrever a cópia offline (opaque = imagem de outro domínio, ex. capas).
    // A página inicial só serve de substituta para navegação: pedido de dados
    // sem rede e sem cache tem que falhar como erro, não receber HTML.
    event.respondWith(
      fetch(req).then(resp => {
        if (resp.ok || resp.type === 'opaque') {
          const copy = resp.clone();
          caches.open(CACHE).then(c => c.put(req, copy));
          return resp;
        }
        if (resp.status >= 500) {
          return caches.match(req).then(hit => hit || resp);
        }
        return resp;
      }).catch(() => caches.match(req).then(hit => {
        if (hit) return hit;
        return isDoc ? caches.match('./index.html') : Response.error();
      }))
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
