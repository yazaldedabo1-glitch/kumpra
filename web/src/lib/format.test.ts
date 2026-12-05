import { test } from 'node:test';
import assert from 'node:assert/strict';
import { fcfa, whatsappLink } from './format.ts';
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
