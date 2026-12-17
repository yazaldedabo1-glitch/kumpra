'use client';

import { useEffect, useState } from 'react';
import { type Locale, t } from '@/lib/i18n.ts';
import type { Product } from '@/lib/product.ts';
import { CONSENT_EVENT } from './CookieConsent.tsx';
import { ProductCard } from './ProductCard.tsx';

/**
 * « Escolhidos para si » : suggestions selon ce que le visiteur a regardé (cookie accepté),
 * sinon les produits populaires. Chargée après la page pour que l'accueil reste en cache.
 */
export function ForYou({ locale, icons }: { locale: Locale; icons: Record<string, string> }) {
  const [state, setState] = useState<{ personalized: boolean; data: Product[] } | null>(null);

  useEffect(() => {
    const load = () =>
      fetch(`/api/sugestoes?locale=${locale}`, { cache: 'no-store' })
        .then((r) => (r.ok ? r.json() : null))
        .then((json) => setState(json))
        .catch(() => setState(null));
    load();
    window.addEventListener(CONSENT_EVENT, load);
    return () => window.removeEventListener(CONSENT_EVENT, load);
  }, [locale]);

  if (!state || state.data.length === 0) return null;
  return (
    <section className="wrap section">
      <h2>{t(locale, state.personalized ? 'for_you' : 'popular')}</h2>
      {state.personalized && <p className="muted small section-sub">{t(locale, 'for_you_sub')}</p>}
      <div className="grid">
        {state.data.map((p) => <ProductCard key={p.id} product={p} locale={locale} icon={icons[p.categorySlug] ?? ''} />)}
      </div>
    </section>
  );
}
