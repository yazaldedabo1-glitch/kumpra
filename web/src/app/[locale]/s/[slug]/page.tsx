import Link from 'next/link';
import { notFound } from 'next/navigation';
import { Header } from '@/components/Header.tsx';
import { Footer } from '@/components/Footer.tsx';
import { Icon } from '@/components/Icon.tsx';
import { ProductCard } from '@/components/ProductCard.tsx';
import { Stars } from '@/components/Stars.tsx';
import { getCategories, getProducts, getShop } from '@/lib/catalog.ts';
import { whatsappLink } from '@/lib/format.ts';
import { type Locale, htmlLang, locales, t } from '@/lib/i18n.ts';
import { siteUrl } from '@/lib/site.ts';

export async function generateMetadata({ params }: { params: Promise<{ locale: string; slug: string }> }) {
  const { slug, locale } = (await params) as { slug: string; locale: Locale };
  const shop = await getShop(locale, slug);
  if (!shop) return {};
  const description = [shop.neighborhood, shop.description].filter(Boolean).join(' · ');
  return {
    title: shop.name,
    description: description || undefined,
    alternates: { canonical: `/${locale}/s/${slug}`, languages: Object.fromEntries(locales.map((l) => [l, `/${l}/s/${slug}`])) },
    openGraph: { title: shop.name, description: description || undefined, url: `${siteUrl}/${locale}/s/${slug}` },
  };
}

export default async function ShopPage({ params }: { params: Promise<{ locale: string; slug: string }> }) {
  const { slug, locale } = (await params) as { slug: string; locale: Locale };
  const shop = await getShop(locale, slug);
  if (!shop) notFound();
  const [categories, products] = await Promise.all([getCategories(locale), getProducts(locale, { shop: slug, perPage: 48 })]);
  const icons = Object.fromEntries(categories.map((c) => [c.slug, c.icon]));
  const url = `${siteUrl}/${locale}/s/${slug}`;

  return (
    <>
      <Header locale={locale} categories={categories} path={`/s/${slug}`} />
      <main className="wrap section">
        <nav className="crumbs"><Link href={`/${locale}`}>{t(locale, 'home')}</Link> › {shop.name}</nav>
        <div className="box">
          <div className="row"><h1>{shop.name}</h1><span className="ok"><Icon name="check" size={16} /> {t(locale, 'verified')}</span></div>
          <p className="small muted">
            {shop.neighborhood}
            {' · '}
            {shop.rating.count > 0 && shop.rating.average != null ? (
              <><Stars value={shop.rating.average} size={13} /> {shop.rating.average.toLocaleString(htmlLang[locale])} ({shop.rating.count} {t(locale, 'reviews')})</>
            ) : (
              t(locale, 'no_reviews')
            )}
          </p>
          {shop.description && <p>{shop.description}</p>}
          {shop.whatsapp && (
            <a className="btn btn-whatsapp" href={whatsappLink(shop.whatsapp, `${shop.name}\n${url}`)} target="_blank" rel="noopener">
              {t(locale, 'shop_contact')}
            </a>
          )}
        </div>
        <h2>{t(locale, 'products')} <small>· {products.length}</small></h2>
        {products.length === 0 ? (
          <p className="muted">{t(locale, 'shop_no_products')}</p>
        ) : (
          <div className="grid">
            {products.map((p) => <ProductCard key={p.id} product={p} locale={locale} icon={icons[p.categorySlug] ?? ''} />)}
          </div>
        )}
      </main>
      <Footer locale={locale} />
    </>
  );
}
