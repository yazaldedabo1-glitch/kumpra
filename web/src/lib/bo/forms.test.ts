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

test('CSV des rapports : BOM, « ; », libellés traduits, cellules neutralisées', async () => {
  const { toCsv } = await import('./reports.ts');
  const csv = toCsv('payouts', [{ date: '2026-12-01 10:00:00', shop: 'Loja "A"; Bissau', period_start: '2026-12-01', period_end: '2026-12-03', gross: 30000, commission: 3000, net: 27000, status: 'paid', method: 'cash', payment_reference: '=HYPERLINK(1)', paid_at: null }], 'fr');
  assert.ok(csv.startsWith('﻿Date;Boutique;'));
  assert.ok(csv.includes('"Loja ""A""; Bissau"'));
  assert.ok(csv.includes(";27000;Payé;Espèces;'=HYPERLINK(1);\r\n"));
});
