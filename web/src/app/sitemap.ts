import type { MetadataRoute } from 'next';
import { getCategories, getProductIndex } from '@/lib/catalog.ts';
import { buildSitemap } from '@/lib/seo.ts';
import { siteUrl } from '@/lib/site.ts';

// régénéré toutes les heures : les nouveaux produits y entrent sans redéployer
export const revalidate = 3600;

export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  try {
    const [categories, products] = await Promise.all([getCategories('pt'), getProductIndex()]);
    return buildSitemap(siteUrl, categories, products);
  } catch {
    // API injoignable : au moins les pages d'accueil, la prochaine génération ajoutera le reste
    return buildSitemap(siteUrl, [], []);
  }
}
