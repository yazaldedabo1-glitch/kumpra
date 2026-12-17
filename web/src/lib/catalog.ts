// Catalogue de la vitrine : API Laravel si API_URL est défini, sinon données de démonstration.
import type { Locale } from './i18n.ts';
import { demoCategories, demoProducts, demoReviews } from './demo.ts';
import { apiBaseUrl } from './api-url.ts';
import { type ApiProduct, type Product, fromApi, inStock, priceFrom } from './product.ts';

export { type Product, type ShopSummary, type Variant, type ApiProduct, fromApi, inStock, priceFrom, variantLabel } from './product.ts';

export interface Category {
  id: number;
  slug: string;
  name: string;
  icon: string;
}

export interface Review {
  id: number;
  rating: number;
  comment: string | null;
  author: string;
  createdAt: string;
}

const apiUrl = apiBaseUrl(process.env.API_URL);
export const usingDemoData = apiUrl === '';

async function api<T>(path: string, locale: Locale): Promise<T | null> {
  const res = await fetch(`${apiUrl}${path}`, {
    headers: { Accept: 'application/json', 'Accept-Language': locale },
    next: { revalidate: 300 },
  });
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`API ${path}: ${res.status}`);
  return (await res.json()) as T;
}

// --- Fonctions utilisées par les pages ---
export async function getCategories(locale: Locale): Promise<Category[]> {
  if (usingDemoData) return demoCategories.map((c) => ({ id: c.id, slug: c.slug, icon: c.icon, name: c.names[locale] }));
  const res = await api<{ data: { id: number; slug: string; name: string; icon: string | null }[] }>('/categories', locale);
  return (res?.data ?? []).map((c) => ({ id: c.id, slug: c.slug, name: c.name, icon: c.icon ?? '' }));
}

export async function getProducts(locale: Locale, opts: { category?: string; shop?: string; perPage?: number } = {}): Promise<Product[]> {
  if (usingDemoData) {
    return demoProducts
      .filter((p) => (!opts.category || p.categorySlug === opts.category) && (!opts.shop || p.shop.slug === opts.shop))
      .slice(0, opts.perPage ?? 48);
  }
  // l'API renvoie au plus 50 produits par page
  const params = new URLSearchParams({ per_page: String(Math.min(opts.perPage ?? 24, 50)) });
  if (opts.category) params.set('category', opts.category);
  if (opts.shop) params.set('shop', opts.shop);
  const res = await api<{ data: ApiProduct[] }>(`/products?${params}`, locale);
  return (res?.data ?? []).map(fromApi);
}

export async function getProduct(locale: Locale, slug: string): Promise<Product | null> {
  if (usingDemoData) return demoProducts.find((p) => p.slug === slug) ?? null;
  const res = await api<{ data: ApiProduct }>(`/products/${encodeURIComponent(slug)}`, locale);
  return res ? fromApi(res.data) : null;
}

export interface ShopPage {
  slug: string;
  name: string;
  neighborhood: string;
  description: string;
  whatsapp: string;
  rating: { average: number | null; count: number };
}

/** Page publique d'une boutique vérifiée (null : inconnue ou pas vérifiée). */
export async function getShop(locale: Locale, slug: string): Promise<ShopPage | null> {
  if (usingDemoData) {
    const shop = demoProducts.find((p) => p.shop.slug === slug)?.shop;
    return shop
      ? { slug, name: shop.name, neighborhood: shop.neighborhood, description: '', whatsapp: '', rating: { average: shop.rating ?? null, count: shop.reviews ?? 0 } }
      : null;
  }
  const res = await api<{ data: { slug: string; name: string; neighborhood: string | null; description: string | null; whatsapp: string | null; phone: string | null; rating?: { average: number | null; count: number } } }>(
    `/shops/${encodeURIComponent(slug)}`,
    locale,
  );
  if (!res) return null;
  const s = res.data;
  return {
    slug: s.slug,
    name: s.name,
    neighborhood: s.neighborhood ?? '',
    description: s.description ?? '',
    whatsapp: s.whatsapp ?? s.phone ?? '',
    rating: s.rating ?? { average: null, count: 0 },
  };
}

/**
 * Tous les produits en vente, pour le plan du site : slug et date de mise en ligne.
 * Pages de 50 (maximum de l'API), [maxPages] au plus pour borner le temps de génération.
 */
export async function getProductIndex(maxPages = 200): Promise<{ slug: string; publishedAt: string | null; shopSlug?: string }[]> {
  if (usingDemoData) return demoProducts.map((p) => ({ slug: p.slug, publishedAt: null, shopSlug: p.shop.slug }));
  const all: { slug: string; publishedAt: string | null; shopSlug?: string }[] = [];
  for (let page = 1; page <= maxPages; page++) {
    const res = await api<{ data: { slug: string; published_at: string | null; shop?: { slug: string } }[]; meta?: { last_page?: number } }>(
      `/products?per_page=50&page=${page}`,
      'pt',
    );
    for (const p of res?.data ?? []) all.push({ slug: p.slug, publishedAt: p.published_at, shopSlug: p.shop?.slug });
    if (!res || page >= (res.meta?.last_page ?? 1)) break;
  }
  return all;
}

/** Derniers avis publiés d'un produit (auteur réduit au prénom par l'API). */
export async function getReviews(locale: Locale, slug: string): Promise<Review[]> {
  if (usingDemoData) return demoReviews[slug] ?? [];
  const res = await api<{ data: { id: number; rating: number; comment: string | null; author: string; created_at: string }[] }>(
    `/products/${encodeURIComponent(slug)}/reviews`,
    locale,
  );
  return (res?.data ?? []).map((r) => ({ id: r.id, rating: r.rating, comment: r.comment, author: r.author, createdAt: r.created_at }));
}

/**
 * Produits semblables à une fiche, appris par l'API à partir des clients qui regardent et achètent
 * les mêmes produits (complétés par le même rayon au prix proche). Les mêmes pour tous : mis en cache.
 */
export async function getSimilar(locale: Locale, product: Product, limit = 8): Promise<Product[]> {
  if (usingDemoData) {
    const price = priceFrom(product);
    return demoProducts
      .filter((p) => p.id !== product.id && p.categorySlug === product.categorySlug && inStock(p))
      .sort((a, b) => Math.abs(priceFrom(a) - price) - Math.abs(priceFrom(b) - price))
      .slice(0, limit);
  }
  const res = await api<{ data: ApiProduct[] }>(`/products/${encodeURIComponent(product.slug)}/similar?limit=${limit}`, locale);
  return (res?.data ?? []).map(fromApi);
}

/**
 * Suggestions « Escolhidos para si » d'un visiteur (identifiant du cookie, null s'il a refusé :
 * produits populaires). Personnelles : jamais mises en cache.
 */
export async function getRecommendations(locale: Locale, visitor: string | null, limit = 12): Promise<Product[]> {
  if (usingDemoData) return demoProducts.filter(inStock).slice(0, limit);
  const res = await fetch(`${apiUrl}/recommendations?limit=${limit}`, {
    headers: { Accept: 'application/json', 'Accept-Language': locale, ...(visitor ? { 'X-Visitor-Id': visitor } : {}) },
    cache: 'no-store',
  });
  if (!res.ok) throw new Error(`API /recommendations: ${res.status}`);
  return ((await res.json()) as { data: ApiProduct[] }).data.map(fromApi);
}

/** Gestes du visiteur (produit vu) ; [forget] efface son historique (cookies refusés). */
export async function sendEvents(visitor: string, events: { type: 'view' | 'search' | 'cart'; product_id?: number; query?: string }[]): Promise<void> {
  if (usingDemoData) return;
  await fetch(`${apiUrl}/events`, {
    method: 'POST',
    headers: { Accept: 'application/json', 'Content-Type': 'application/json', 'X-Visitor-Id': visitor },
    body: JSON.stringify({ events }),
    cache: 'no-store',
  });
}

export async function forgetVisitor(visitor: string): Promise<void> {
  if (usingDemoData) return;
  await fetch(`${apiUrl}/events`, { method: 'DELETE', headers: { Accept: 'application/json', 'X-Visitor-Id': visitor }, cache: 'no-store' });
}

/** Délai de livraison dans Bissau, du quartier le plus rapide au plus lent (réglé par l'admin). */
export async function getDeliveryEstimate(locale: Locale): Promise<{ min: number; max: number }> {
  if (usingDemoData) return { min: 45, max: 180 };
  const res = await api<{ data: { min_minutes: number; max_minutes: number }[]; default: { min: number; max: number } }>('/delivery-zones', locale);
  const zones = res?.data ?? [];
  if (!zones.length) return res?.default ?? { min: 60, max: 180 };
  return { min: Math.min(...zones.map((z) => z.min_minutes)), max: Math.max(...zones.map((z) => z.max_minutes)) };
}
