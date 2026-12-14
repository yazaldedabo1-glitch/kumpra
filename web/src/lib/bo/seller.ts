import 'server-only';
import { redirect } from 'next/navigation';
import { ApiError, api, requireUser } from './api.ts';
import type { Shop, User } from './types.ts';

/** Boutique du vendeur connecté, ou null s'il n'en a pas encore demandé. */
export async function getMyShop(): Promise<Shop | null> {
  try {
    return (await api<{ data: Shop }>('GET', '/seller/shop')).data;
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) return null;
    throw e;
  }
}

/**
 * Pages de l'espace vendeur qui ont besoin d'une boutique validée.
 * Sans boutique validée : l'admin repart vers son tableau de bord, les autres vers l'accueil vendeur
 * (formulaire de demande ou statut de la boutique) au lieu d'une page en erreur.
 */
export async function requireSeller(): Promise<{ user: User; shop: Shop }> {
  const user = await requireUser();
  const shop = await getMyShop();
  if (!shop || shop.status !== 'verified') redirect(user.role === 'admin' && !shop ? '/admin' : '/vendedor');
  return { user, shop };
}
