import { test } from 'node:test';
import assert from 'node:assert/strict';
import { durationRange, fcfa, whatsappLink } from './format.ts';
import { variantLabel } from './catalog.ts';

test('fcfa formate les milliers sans décimales', () => {
  assert.equal(fcfa(95000), '95 000 FCFA');
  assert.equal(fcfa(500), '500 FCFA');
  assert.equal(fcfa(1250000), '1 250 000 FCFA');
});

test('whatsappLink nettoie le numéro et encode le message', () => {
  assert.equal(whatsappLink('+245 955 000 000', 'Olá & obrigado'), 'https://wa.me/245955000000?text=Ol%C3%A1%20%26%20obrigado');
});

test('variantLabel assemble les attributs', () => {
  assert.equal(variantLabel({ color: 'Preto', size: 'M' }), 'Preto · M');
  assert.equal(variantLabel(null), '—');
});

test('API_URL : adresse du serveur ou de l\'API, même résultat', async () => {
  const { apiBaseUrl } = await import('./api-url.ts');
  assert.equal(apiBaseUrl('https://api.kumpra.gw'), 'https://api.kumpra.gw/api/v1');
  assert.equal(apiBaseUrl('https://api.kumpra.gw/'), 'https://api.kumpra.gw/api/v1');
  assert.equal(apiBaseUrl('https://api.kumpra.gw/api/v1/'), 'https://api.kumpra.gw/api/v1');
  assert.equal(apiBaseUrl(''), '');
  assert.equal(apiBaseUrl(undefined), '');
});

test('durationRange écrit un délai de livraison court', () => {
  assert.equal(durationRange(60, 120), '1–2 h');
  assert.equal(durationRange(45, 120), '45 min – 2 h');
  assert.equal(durationRange(90, 180), '1 h 30 – 3 h');
  assert.equal(durationRange(30, 30), '30 min');
  assert.equal(durationRange(15, 30), '15–30 min');
});
