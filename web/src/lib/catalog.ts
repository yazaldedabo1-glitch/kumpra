// Catalogue de la vitrine : API Laravel si API_URL est défini, sinon données de démonstration.
import type { Locale } from './i18n.ts';
import { demoCategories, demoProducts, demoReviews } from './demo.ts';
import { apiBaseUrl } from './api-url.ts';

export interface Category {
  id: number;
  slug: string;
  name: string;
  icon: string;
}

export interface Variant {
  id: number;
  label: string;
  price: number;
  compareAtPrice: number | null;
  stock: number;
}

export interface ShopSummary {
  slug: string;
  name: string;
  neighborhood: string;
  rating?: number;
  reviews?: number;
  sales?: number;
}

export interface Product {
  id: number;
  slug: string;
  name: string;
  description: string;
  categorySlug: string;
  shop: ShopSummary;
  variants: Variant[];
  images: { url: string; thumbUrl: string; width: number; height: number }[];
  /** Note moyenne des avis publiés (null : pas encore d'avis). */
  rating?: { average: number | null; count: number };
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

// --- Conversion des réponses de l'API (API Resources Laravel) ---
interface ApiVariant { id: number; attributes: Record<string, string> | null; price: number; compare_at_price: number | null; stock: number }
interface ApiProduct {
  id: number; slug: string; name: string; description: string | null;
  category?: { slug: string } | null;
  shop?: { slug: string; name: string; neighborhood: string | null };
  variants?: ApiVariant[];
  images?: { url: string; thumb_url: string; width: number; height: number }[];
  rating?: { average: number | null; count: number };
}

export function variantLabel(attributes: Record<string, string> | null): string {
  const values = Object.values(attributes ?? {}).filter(Boolean);
  return values.length ? values.join(' · ') : '—';
}

function fromApi(p: ApiProduct): Product {
  return {
    id: p.id,
    slug: p.slug,
    name: p.name,
    description: p.description ?? '',
    categorySlug: p.category?.slug ?? '',
    shop: { slug: p.shop?.slug ?? '', name: p.shop?.name ?? '', neighborhood: p.shop?.neighborhood ?? '' },
    variants: (p.variants ?? []).map((v) => ({ id: v.id, label: variantLabel(v.attributes), price: v.price, compareAtPrice: v.compare_at_price, stock: v.stock })),
    images: (p.images ?? []).map((i) => ({ url: i.url, thumbUrl: i.thumb_url, width: i.width, height: i.height })),
    rating: p.rating,
  };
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

export function priceFrom(p: Product): number {
  return Math.min(...p.variants.map((v) => v.price));
}

export function inStock(p: Product): boolean {
  return p.variants.some((v) => v.stock > 0);
}

/** Délai de livraison dans Bissau, du quartier le plus rapide au plus lent (réglé par l'admin). */
export async function getDeliveryEstimate(locale: Locale): Promise<{ min: number; max: number }> {
  if (usingDemoData) return { min: 45, max: 180 };
  const res = await api<{ data: { min_minutes: number; max_minutes: number }[]; default: { min: number; max: number } }>('/delivery-zones', locale);
  const zones = res?.data ?? [];
  if (!zones.length) return res?.default ?? { min: 60, max: 180 };
  return { min: Math.min(...zones.map((z) => z.min_minutes)), max: Math.max(...zones.map((z) => z.max_minutes)) };
}
