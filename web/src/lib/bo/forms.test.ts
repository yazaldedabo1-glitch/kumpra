import { test } from 'node:test';
import assert from 'node:assert/strict';
import { attributesLabel, parseVariants } from './forms.ts';

test('parseVariants lit les lignes, ignore celles sans prix et nettoie les montants', () => {
  const f = new FormData();
  for (const [label, price, compare, stock, id] of [['Preto', '95 000', '', '4', '11'], ['Azul', '95000', '100.000', '-2', ''], ['', '', '', '', '']]) {
    f.append('variant_label', label); f.append('variant_price', price); f.append('variant_compare', compare); f.append('variant_stock', stock); f.append('variant_id', id);
  }
  assert.deepEqual(parseVariants(f), [
    { id: 11, attributes: { opcao: 'Preto' }, price: 95000, compare_at_price: null, stock: 4 },
    { attributes: { opcao: 'Azul' }, price: 95000, compare_at_price: 100000, stock: 0 },
  ]);
});

test('attributesLabel assemble les valeurs', () => {
  assert.equal(attributesLabel({ cor: 'Preto', tamanho: 'M' }), 'Preto · M');
  assert.equal(attributesLabel(null), '');
});
