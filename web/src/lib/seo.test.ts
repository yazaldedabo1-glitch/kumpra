import { test } from 'node:test';
import assert from 'node:assert/strict';
import { buildRobots, buildSitemap } from './seo.ts';

test('plan du site : accueil, catégories et produits dans les trois langues, avec hreflang', () => {
  const map = buildSitemap('https://kumpra.gw', [{ slug: 'telemoveis' }], [{ slug: 'tecno-spark-20', publishedAt: '2026-12-01T10:00:00Z' }]);
  assert.equal(map.length, 9);
  const product = map.find((e) => e.url === 'https://kumpra.gw/kea/p/tecno-spark-20');
  assert.ok(product);
  assert.deepEqual(product.alternates?.languages, {
    'pt-GW': 'https://kumpra.gw/pt/p/tecno-spark-20',
    pov: 'https://kumpra.gw/kea/p/tecno-spark-20',
    fr: 'https://kumpra.gw/fr/p/tecno-spark-20',
  });
  assert.deepEqual(product.lastModified, new Date('2026-12-01T10:00:00Z'));
  assert.ok(map.some((e) => e.url === 'https://kumpra.gw/fr/c/telemoveis'));
  assert.ok(map.some((e) => e.url === 'https://kumpra.gw/pt' && e.priority === 1));
});

test('plan du site : une page par boutique, sans doublon', () => {
  const map = buildSitemap('https://kumpra.gw', [], [
    { slug: 'a', publishedAt: null, shopSlug: 'loja-djassi' },
    { slug: 'b', publishedAt: null, shopSlug: 'loja-djassi' },
    { slug: 'c', publishedAt: null },
  ]);
  const shops = map.filter((e) => e.url.includes('/s/'));
  assert.deepEqual(shops.map((e) => e.url), ['https://kumpra.gw/pt/s/loja-djassi', 'https://kumpra.gw/kea/s/loja-djassi', 'https://kumpra.gw/fr/s/loja-djassi']);
});

test('robots.txt : vitrine ouverte, back-office fermé, lien vers le plan du site', () => {
  const robots = buildRobots('https://kumpra.gw');
  const rule = Array.isArray(robots.rules) ? robots.rules[0] : robots.rules;
  assert.equal(rule.allow, '/');
  assert.deepEqual(rule.disallow, ['/admin', '/vendedor', '/conta', '/entrar']);
  assert.equal(robots.sitemap, 'https://kumpra.gw/sitemap.xml');
});
