// Plan du site (sitemap.xml) et robots.txt de la vitrine publique, pour que les produits soient trouvés sur Google.
import type { MetadataRoute } from 'next';
import { htmlLang, locales } from './i18n.ts';

/** Une page publique dans les trois langues, avec les liens hreflang entre elles (kriol : « pov »). */
function localized(siteUrl: string, path: string, extra: Partial<MetadataRoute.Sitemap[number]> = {}): MetadataRoute.Sitemap {
  const languages = Object.fromEntries(locales.map((l) => [htmlLang[l], `${siteUrl}/${l}${path}`]));
  return locales.map((l) => ({ url: `${siteUrl}/${l}${path}`, alternates: { languages }, ...extra }));
}

export function buildSitemap(
  siteUrl: string,
  categories: { slug: string }[],
  products: { slug: string; publishedAt: string | null; shopSlug?: string }[],
): MetadataRoute.Sitemap {
  const shops = [...new Set(products.map((p) => p.shopSlug).filter((s): s is string => !!s))];
  return [
    ...localized(siteUrl, '', { changeFrequency: 'daily', priority: 1 }),
    ...categories.flatMap((c) => localized(siteUrl, `/c/${c.slug}`, { changeFrequency: 'daily', priority: 0.8 })),
    ...shops.flatMap((s) => localized(siteUrl, `/s/${s}`, { changeFrequency: 'daily', priority: 0.7 })),
    ...products.flatMap((p) =>
      localized(siteUrl, `/p/${p.slug}`, {
        changeFrequency: 'weekly',
        priority: 0.6,
        ...(p.publishedAt ? { lastModified: new Date(p.publishedAt) } : {}),
      }),
    ),
  ];
}

/** Espace vendeur, admin, compte et connexion : jamais indexés. */
export const privatePaths = ['/admin', '/vendedor', '/conta', '/entrar'];

export function buildRobots(siteUrl: string): MetadataRoute.Robots {
  return {
    rules: [{ userAgent: '*', allow: '/', disallow: privatePaths }],
    sitemap: `${siteUrl}/sitemap.xml`,
    host: siteUrl,
  };
}
