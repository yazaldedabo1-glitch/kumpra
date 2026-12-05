import Link from 'next/link';
import { notFound } from 'next/navigation';
import { Header } from '@/components/Header.tsx';
import { Footer } from '@/components/Footer.tsx';
import { ProductCard } from '@/components/ProductCard.tsx';
import { getCategories, getProducts } from '@/lib/catalog.ts';
import { type Locale, locales, t } from '@/lib/i18n.ts';

export async function generateStaticParams({ params }: { params: { locale: string } }) {
  return (await getCategories(params.locale as Locale)).map((c) => ({ slug: c.slug }));
}

export async function generateMetadata({ params }: { params: Promise<{ locale: string; slug: string }> }) {
  const { slug } = await params;
  const locale = (await params).locale as Locale;
  const category = (await getCategories(locale)).find((c) => c.slug === slug);
  if (!category) return {};
  return {
    title: category.name,
    alternates: { canonical: `/${locale}/c/${slug}`, languages: Object.fromEntries(locales.map((l) => [l, `/${l}/c/${slug}`])) },
  };
}

export default async function CategoryPage({ params }: { params: Promise<{ locale: string; slug: string }> }) {
  const { slug } = await params;
  const locale = (await params).locale as Locale;
  const categories = await getCategories(locale);
  const category = categories.find((c) => c.slug === slug);
  if (!category) notFound();
  const products = await getProducts(locale, { category: slug, perPage: 48 });

  return (
    <>
      <Header locale={locale} categories={categories} path={`/c/${slug}`} />
      <main className="wrap section">
        <nav className="crumbs"><Link href={`/${locale}`}>{t(locale, 'home')}</Link> › {category.name}</nav>
        <h1>{category.name} <small>· {products.length} {t(locale, 'products')}</small></h1>
        {products.length === 0 ? (
          <p className="muted">{t(locale, 'no_products')}</p>
        ) : (
          <div className="grid">
            {products.map((p) => <ProductCard key={p.id} product={p} locale={locale} icon={category.icon} />)}
          </div>
        )}
      </main>
      <Footer locale={locale} />
    </>
  );
}
