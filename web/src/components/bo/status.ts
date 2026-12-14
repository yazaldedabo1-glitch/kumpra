import type { BoKey } from '@/lib/bo/i18n.ts';
import type { ItemStatus, OrderStatus, ProductStatus, ShopStatus } from '@/lib/bo/types.ts';

type Tone = 'green' | 'yellow' | 'red' | 'grey' | 'blue';

export const shopStatus: Record<ShopStatus, [BoKey, Tone]> = {
  pending: ['status_pending', 'yellow'], verified: ['status_verified', 'green'], rejected: ['status_rejected', 'red'], suspended: ['status_suspended', 'red'],
};
export const productStatus: Record<ProductStatus, [BoKey, Tone]> = {
  draft: ['p_draft', 'grey'], pending_review: ['p_pending_review', 'yellow'], active: ['p_active', 'green'], rejected: ['p_rejected', 'red'], archived: ['p_archived', 'grey'],
};
export const orderStatus: Record<OrderStatus, [BoKey, Tone]> = {
  pending: ['o_pending', 'yellow'], confirmed: ['o_confirmed', 'blue'], preparing: ['o_preparing', 'blue'], out_for_delivery: ['o_out_for_delivery', 'blue'],
  delivered: ['o_delivered', 'green'], cancelled: ['o_cancelled', 'red'], returned: ['o_returned', 'red'],
};
export const itemStatus: Record<ItemStatus, [BoKey, Tone]> = {
  pending: ['i_pending', 'yellow'], confirmed: ['i_confirmed', 'blue'], ready: ['i_ready', 'green'], delivered: ['i_delivered', 'green'], cancelled: ['i_cancelled', 'red'],
};

export function shortDate(iso: string | null | undefined, locale: string): string {
  if (!iso) return '—';
  return new Date(iso).toLocaleDateString(locale === 'fr' ? 'fr-FR' : 'pt-PT', { day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit', timeZone: 'Africa/Bissau' });
}

/** Jour seul (« 27/10/2026 »), pour les périodes de reversement. */
export function dayDate(iso: string | null | undefined, locale: string): string {
  if (!iso) return '—';
  return new Date(iso.length === 10 ? `${iso}T12:00:00Z` : iso).toLocaleDateString(locale === 'fr' ? 'fr-FR' : 'pt-PT', { day: '2-digit', month: '2-digit', year: 'numeric', timeZone: 'Africa/Bissau' });
}

/** Heure seule (« 14:30 »), à l'heure de Bissau. */
export function hourOf(iso: string | null | undefined, locale: string): string {
  if (!iso) return '—';
  return new Date(iso).toLocaleTimeString(locale === 'fr' ? 'fr-FR' : 'pt-PT', { hour: '2-digit', minute: '2-digit', timeZone: 'Africa/Bissau' });
}
