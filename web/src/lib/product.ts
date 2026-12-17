// Produit de la vitrine et conversion des réponses de l'API : sans dépendance serveur, utilisable dans le navigateur.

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

// --- Conversion des réponses de l'API (API Resources Laravel) ---
interface ApiVariant { id: number; attributes: Record<string, string> | null; price: number; compare_at_price: number | null; stock: number }
export interface ApiProduct {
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

export function fromApi(p: ApiProduct): Product {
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

export function priceFrom(p: Product): number {
  return Math.min(...p.variants.map((v) => v.price));
}

export function inStock(p: Product): boolean {
  return p.variants.some((v) => v.stock > 0);
}
