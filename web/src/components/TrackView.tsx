'use client';

import { useEffect } from 'react';
import { readConsent } from '@/lib/visitor.ts';

/** Signale le produit vu (pour les suggestions), seulement si le visiteur a accepté les cookies. */
export function TrackView({ productId }: { productId: number }) {
  useEffect(() => {
    if (readConsent(document.cookie) !== 'yes') return;
    fetch('/api/eventos', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ productId }),
      keepalive: true,
    }).catch(() => {});
  }, [productId]);
  return null;
}
