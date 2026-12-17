import Link from 'next/link';
import { Header } from '@/components/Header.tsx';
import { Footer } from '@/components/Footer.tsx';
import { Icon } from '@/components/Icon.tsx';
import { ProductCard } from '@/components/ProductCard.tsx';
import { ForYou } from '@/components/ForYou.tsx';
import { getCategories, getProducts } from '@/lib/catalog.ts';
import { type Locale, locales, t } from '@/lib/i18n.ts';
import { androidAppUrl } from '@/lib/site.ts';

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }) {
  const locale = (await params).locale as Locale;
  return { alternates: { canonical: `/${locale}`, languages: Object.fromEntries(locales.map((l) => [l, `/${l}`])) } };
}

export default async function Home({ params }: { params: Promise<{ locale: string }> }) {
  const locale = (await params).locale as Locale;
  const [categories, products] = await Promise.all([getCategories(locale), getProducts(locale, { perPage: 12 })]);
  const iconOf = (slug: string) => categories.find((c) => c.slug === slug)?.icon ?? '';

  return (
    <>
      <Header locale={locale} categories={categories} />
      <main>
        <section className="hero">
          <div className="wrap hero-inner">
            <div>
              <h1>{t(locale, 'hero_title')}</h1>
              <p>{t(locale, 'hero_text')}</p>
              <div className="hero-cta">
                {androidAppUrl ? (
                  <a className="btn btn-caju" href={androidAppUrl}>{t(locale, 'get_app')}</a>
                ) : (
                  <span className="btn btn-caju disabled">{t(locale, 'app_soon')}</span>
                )}
              </div>
            </div>
            <ul className="trust">
              <li><Icon name="check" /> {t(locale, 'verified_sellers')}</li>
              <li><Icon name="cash" /> {t(locale, 'pay_on_delivery')}</li>
              <li><Icon name="moto" /> {t(locale, 'moto_delivery')}</li>
              <li><Icon name="camera" /> {t(locale, 'real_photos')}</li>
            </ul>
          </div>
        </section>

        <section className="wrap section">
          <h2>{t(locale, 'categories')}</h2>
          <div className="cat-grid">
            {categories.map((c) => (
              <Link key={c.slug} href={`/${locale}/c/${c.slug}`} className="cat">
                <span className="cat-icon"><Icon name={c.icon} size={28} /></span>
                {c.name}
              </Link>
            ))}
          </div>
        </section>

        <ForYou locale={locale} icons={Object.fromEntries(categories.map((c) => [c.slug, c.icon]))} />

        <section className="wrap section">
          <h2>{t(locale, 'best_sellers')}</h2>
          <div className="grid">
            {products.map((p) => <ProductCard key={p.id} product={p} locale={locale} icon={iconOf(p.categorySlug)} />)}
          </div>
        </section>

        <section className="wrap section">
          <h2>{t(locale, 'how_title')}</h2>
          <ol className="how">
            <li>{t(locale, 'how_1')}</li>
            <li>{t(locale, 'how_2')}</li>
            <li>{t(locale, 'how_3')}</li>
          </ol>
        </section>
      </main>
      <Footer locale={locale} />
    </>
  );
}
