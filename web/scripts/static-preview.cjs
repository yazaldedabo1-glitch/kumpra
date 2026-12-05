// Préversion statique de tout le site web (vitrine + espace vendeur + admin), en mode démonstration.
// Parcourt le site servi par `next start` (API_URL vide), enregistre le HTML rendu par le serveur,
// retire le JavaScript et réécrit les liens en chemins relatifs : le dossier preview/ s'ouvre sans serveur.
// Usage : npm run build && (DEMO_MODE=1 npx next start -p 3100 &) && node scripts/static-preview.cjs http://127.0.0.1:3100
const { chromium } = require('playwright');
const fs = require('node:fs');
const path = require('node:path');

const base = (process.argv[2] ?? 'http://127.0.0.1:3100').replace(/\/$/, '');
const dest = path.resolve('preview');

/** /admin/encomendas?status=confirmed -> admin/encomendas/q-status-confirmed/index.html */
function fileFor(url) {
  const u = new URL(url, base);
  let p = u.pathname.replace(/^\/|\/$/g, '');
  const q = [...u.searchParams].filter(([k]) => k !== 'ok' && k !== 'erro').map(([k, v]) => `${k}-${v || 'all'}`).join('-');
  if (q) p = `${p}/q-${q.replace(/[^\w-]/g, '')}`;
  return path.join(p, 'index.html');
}

function rewrite(html, file) {
  const depth = file.split(path.sep).length - 1;
  const up = depth ? '../'.repeat(depth) : './';
  const asset = (p) => up + p.replace(/^_next\//, 'static/');
  return html
    .replace(/<script\b(?![^>]*application\/ld\+json)[^>]*>[\s\S]*?<\/script>/g, '')
    .replace(/<link[^>]+rel="(?:preload|modulepreload|expect)"[^>]*>/g, '')
    .replace(/<input type="hidden" name="\$ACTION[^>]*>/g, '')
    // formulaires inertes dans la préversion (aucun serveur derrière) : ils rechargent la même page
    .replace(/<form([^>]*)>/g, (_, attrs) => `<form${attrs.replace(/ (action|method|encType)="[^"]*"/g, '')} action="" method="get">`)
    .replace(/(href|src)="\/(?!\/)([^"#]*)"/g, (_, attr, p) => {
      const clean = p.replace(/&amp;/g, '&');
      if (/\.(css|png|svg|ico|woff2?|jpg|webp)(\?|$)/.test(clean.split('?')[0])) return `${attr}="${asset(clean.split('?')[0])}"`;
      return `${attr}="${up}${fileFor('/' + clean).split(path.sep).join('/')}"`;
    });
}

async function crawl(ctx, starts, allow, seen, assets) {
  // fetch() depuis une page du site : mêmes cookies que le navigateur, HTML brut rendu par le serveur
  const page = ctx.pages()[0] ?? (await ctx.newPage());
  if (!page.url().startsWith(base)) await page.goto(`${base}/entrar`);
  const queue = [...starts];
  while (queue.length) {
    const url = queue.shift();
    const file = fileFor(url);
    if (seen.has(file)) continue;
    seen.add(file);
    const { status, html } = await page.evaluate(async (u) => {
      const r = await fetch(u, { redirect: 'manual' });
      return { status: r.status, html: await r.text() };
    }, url);
    if (status !== 200) { console.warn(`  ${status} ${url}`); continue; }
    for (const m of html.matchAll(/(?:href|src)="(\/[^"#]*)"/g)) {
      const link = m[1].replace(/&amp;/g, '&');
      if (/\.(css|png|svg|ico|woff2?)$/.test(link.split('?')[0])) assets.add(link.split('?')[0]);
      else if (allow(link)) queue.push(link);
    }
    const target = path.join(dest, file);
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.writeFileSync(target, rewrite(html, file));
  }
}

async function login(browser, phone) {
  const ctx = await browser.newContext();
  const page = await ctx.newPage();
  await page.goto(`${base}/entrar`);
  await page.fill('input[name=phone]', phone);
  await page.click('button');
  await page.fill('input[name=code]', '123456');
  await page.click('button');
  await page.waitForLoadState('networkidle');
  return ctx;
}

(async () => {
  fs.rmSync(dest, { recursive: true, force: true });
  const browser = await chromium.launch();
  const seen = new Set();
  const assets = new Set();
  const anon = await browser.newContext();
  await crawl(anon, ['/pt', '/kea', '/fr', '/entrar'], (l) => /^\/(pt|kea|fr)(\/|$)/.test(l) && !l.includes('?'), seen, assets);
  await crawl(await login(browser, '955000101'), ['/vendedor'], (l) => l.startsWith('/vendedor'), seen, assets);
  await crawl(await login(browser, '955000001'), ['/admin'], (l) => l.startsWith('/admin'), seen, assets);
  for (const a of assets) {
    const res = await anon.request.get(base + a);
    if (!res.ok()) continue;
    const target = path.join(dest, a.replace(/^\/_next\//, 'static/'));
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.writeFileSync(target, await res.body());
  }
  fs.writeFileSync(path.join(dest, 'index.html'),
    '<!DOCTYPE html><html lang="pt"><head><meta charset="utf-8"><meta http-equiv="refresh" content="0; url=pt/index.html"><title>Kumpra</title></head><body><a href="pt/index.html">Kumpra</a></body></html>\n');
  await browser.close();
  console.log(`Préversion : ${seen.size} pages, ${assets.size} fichiers dans ${dest}`);
})().catch((e) => { console.error(e); process.exit(1); });
