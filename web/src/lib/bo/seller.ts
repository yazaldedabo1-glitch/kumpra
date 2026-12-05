import 'server-only';
import { ApiError, api } from './api.ts';
import type { Shop } from './types.ts';

/** Boutique du vendeur connecté, ou null s'il n'en a pas encore demandé. */
export async function getMyShop(): Promise<Shop | null> {
  try {
    return (await api<{ data: Shop }>('GET', '/seller/shop')).data;
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) return null;
    throw e;
  }
}
