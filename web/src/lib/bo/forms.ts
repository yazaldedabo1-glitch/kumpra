// Lecture des formulaires (fonctions pures, testées dans forms.test.ts).
import type { ApiVariant } from './types.ts';

const amount = (raw: string) => Math.round(Number(raw.replace(/[^\d]/g, '')));

/** Lignes de variantes du formulaire produit (variant_label[], variant_price[]…) ; les lignes sans prix sont ignorées. */
export function parseVariants(f: FormData): ApiVariant[] {
  const col = (k: string) => f.getAll(k).map((x) => String(x).trim());
  const [labels, prices, compares, stocks, ids] = ['variant_label', 'variant_price', 'variant_compare', 'variant_stock', 'variant_id'].map(col);
  return prices.flatMap((price, i) => {
    if (!price) return [];
    const label = labels[i] ?? '';
    return [{
      ...(ids[i] ? { id: Number(ids[i]) } : {}),
      attributes: label ? { opcao: label } : null,
      price: amount(price),
      compare_at_price: compares[i] ? amount(compares[i]) : null,
      stock: Math.max(0, Math.round(Number(stocks[i] || 0)) || 0),
    }];
  });
}

/** Libellé lisible d'une variante à partir de ses attributs. */
export function attributesLabel(attributes: Record<string, string> | null | undefined): string {
  const values = Object.values(attributes ?? {}).filter(Boolean);
  return values.join(' · ');
}
