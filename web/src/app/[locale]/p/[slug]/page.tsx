import Link from 'next/link';
import { notFound } from 'next/navigation';
import { Header } from '@/components/Header.tsx';
import { Footer } from '@/components/Footer.tsx';
import { Icon } from '@/components/Icon.tsx';
import { Photo } from '@/components/Photo.tsx';
import { ProductCard } from '@/components/ProductCard.tsx';
import { getCategories, getDeliveryEstimate, getProduct, getProducts, getReviews, inStock, priceFrom } from '@/lib/catalog.ts';
import { Stars } from '@/components/Stars.tsx';
import { durationRange, fcfa, whatsappLink } from '@/lib/format.ts';
import { type Locale, htmlLang, locales, t } from '@/lib/i18n.ts';
import { siteUrl, whatsappNumber } from '@/lib/site.ts';

// les 50 produits les plus récents sont préparés à la compilation, les autres à la première visite
export async function generateStaticParams({ params }: { params: { locale: string } }) {
  return (await getProducts(params.locale as Locale, { perPage: 50 })).map((p) => ({ slug: p.slug }));
}

// Balises Open Graph : l'aperçu WhatsApp / Facebook montre photo, nom et prix.
export async function generateMetadata({ params }: { params: Promise<{ locale: string; slug: string }> }) {
  const { slug } = await params;
  const locale = (await params).locale as Locale;
  const product = await getProduct(locale, slug);
  if (!product) return {};
  const title = `${product.name} · ${fcfa(priceFrom(product))}`;
  const image = product.images[0];
  return {
    title,
    description: product.description,
    alternates: { canonical: `/${locale}/p/${slug}`, languages: Object.fromEntries(locales.map((l) => [l, `/${l}/p/${slug}`])) },
    openGraph: { title, description: product.description, locale: htmlLang[locale], images: image ? [{ url: image.url, width: image.width, height: image.height }] : [] },
  };
}

export default async function ProductPage({ params }: { params: Promise<{ locale: string; slug: string }> }) {
  const { slug } = await params;
  const locale = (await params).locale as Locale;
  const [categories, product, reviews, eta] = await Promise.all([
    getCategories(locale), getProduct(locale, slug), getReviews(locale, slug).catch(() => []), getDeliveryEstimate(locale).catch(() => ({ min: 60, max: 180 })),
  ]);
  if (!product) notFound();
  const rating = product.rating?.average != null ? product.rating : null;
  const number = (n: number) => n.toLocaleString(htmlLang[locale], { maximumFractionDigits: 1 });
  const category = categories.find((c) => c.slug === product.categorySlug);
  // produits semelhantes (même catégorie, prix proche) et autres produits de la boutique
  const [sameCategory, sameShop] = await Promise.all([
    getProducts(locale, { category: product.categorySlug, perPage: 24 }).catch(() => []),
    product.shop.slug ? getProducts(locale, { shop: product.shop.slug, perPage: 9 }).catch(() => []) : Promise.resolve([]),
  ]);
  const price = priceFrom(product);
  const similar = sameCategory
    .filter((p) => p.id !== product.id && inStock(p))
    .sort((a, b) => Math.abs(priceFrom(a) - price) - Math.abs(priceFrom(b) - price))
    .slice(0, 8);
  const fromShop = sameShop.filter((p) => p.id !== product.id).slice(0, 8);
  const icons = Object.fromEntries(categories.map((c) => [c.slug, c.icon]));
  const url = `${siteUrl}/${locale}/p/${slug}`;
  const orderText = `${t(locale, 'order_message')} ${product.name} (${fcfa(priceFrom(product))})\n${url}`;
  const jsonLd = {
    '@context': 'https://schema.org',
    '@type': 'Product',
    name: product.name,
    description: product.description,
    image: product.images.map((i) => i.url),
    offers: product.variants.map((v) => ({
      '@type': 'Offer',
      name: v.label,
      price: v.price,
      priceCurrency: 'XOF',
      availability: v.stock > 0 ? 'https://schema.org/InStock' : 'https://schema.org/OutOfStock',
      seller: { '@type': 'Organization', name: product.shop.name },
    })),
    // étoiles dans les résultats Google
    ...(rating ? { aggregateRating: { '@type': 'AggregateRating', ratingValue: rating.average, reviewCount: rating.count, bestRating: 5 } } : {}),
    ...(reviews.length
      ? { review: reviews.slice(0, 5).map((r) => ({ '@type': 'Review', author: { '@type': 'Person', name: r.author }, reviewRating: { '@type': 'Rating', ratingValue: r.rating, bestRating: 5 }, reviewBody: r.comment ?? undefined, datePublished: r.createdAt.slice(0, 10) })) }
      : {}),
  };

  return (
    <>
      <Header locale={locale} categories={categories} path={`/p/${slug}`} />
      <main className="wrap section">
        <nav className="crumbs">
          <Link href={`/${locale}`}>{t(locale, 'home')}</Link>
          {category && <> › <Link href={`/${locale}/c/${category.slug}`}>{category.name}</Link></>}
        </nav>
        <article className="product">
          <div className="product-photo">
            <Photo product={product} icon={category?.icon ?? ''} />
            <span className="pill pill-white"><Icon name="camera" size={14} /> {t(locale, 'real_photos')}</span>
          </div>
          <div className="product-info">
            <h1>{product.name}</h1>
            <p className="small muted rating-line">
              {rating ? <><Stars value={rating.average!} /> {number(rating.average!)} · {rating.count} {t(locale, 'reviews')}</> : t(locale, 'no_reviews')}
            </p>
            <p className="price big">{fcfa(priceFrom(product))}</p>
            <p className="muted">{product.description}</p>

            {product.variants.length > 1 && (
              <>
                <h2 className="label">{t(locale, 'options')}</h2>
                <ul className="variants">
                  {product.variants.map((v) => (
                    <li key={v.id} className={v.stock > 0 ? undefined : 'out'}>
                      <span>{v.label}</span>
                      <span>{v.stock > 0 ? fcfa(v.price) : t(locale, 'out_of_stock')}</span>
                    </li>
                  ))}
                </ul>
              </>
            )}

            <div className="box">
              <div className="row"><strong>{product.shop.name}</strong><span className="ok"><Icon name="check" size={16} /> {t(locale, 'verified')}</span></div>
              <p className="small muted">
                {t(locale, 'sold_by')} {product.shop.name} · {product.shop.neighborhood}
                {product.shop.rating ? <> · <Icon name="star" size={13} className="star" /> {product.shop.rating.toLocaleString(htmlLang[locale])} ({product.shop.reviews} {t(locale, 'reviews')}) · {product.shop.sales} {t(locale, 'sales')}</> : null}
              </p>
              {product.shop.slug && <p className="small"><Link href={`/${locale}/s/${product.shop.slug}`}>{t(locale, 'see_shop')} ›</Link></p>}
            </div>
            <div className="box">
              <div className="row"><span><Icon name="moto" size={18} /> {t(locale, 'delivery_bissau')}</span><strong>{fcfa(1000)}</strong></div>
              <p className="small muted">{t(locale, 'delivery_note').replace('{range}', durationRange(eta.min, eta.max))}</p>
            </div>

            <div className="actions">
              {inStock(product) ? (
                <a className="btn btn-whatsapp" href={whatsappLink(whatsappNumber, orderText)} target="_blank" rel="noopener">
                  <Icon name="whatsapp" /> {t(locale, 'order_whatsapp')}
                </a>
              ) : (
                <span className="btn disabled">{t(locale, 'out_of_stock')}</span>
              )}
              <a className="btn btn-outline" href={`https://wa.me/?text=${encodeURIComponent(`${product.name}\n${url}`)}`} target="_blank" rel="noopener">
                <Icon name="share" size={18} /> {t(locale, 'share')}
              </a>
            </div>
          </div>
        </article>
        <section className="reviews">
          <h2>{t(locale, 'reviews_title')}</h2>
          {reviews.length === 0 && <p className="muted">{t(locale, 'no_reviews')}</p>}
          {reviews.slice(0, 10).map((r) => (
            <div key={r.id} className="box review">
              <div className="row">
                <span><Stars value={r.rating} /> <strong>{r.author}</strong></span>
                <span className="small muted">{new Date(r.createdAt).toLocaleDateString(htmlLang[locale])}</span>
              </div>
              {r.comment && <p>{r.comment}</p>}
              <p className="small ok"><Icon name="check" size={14} /> {t(locale, 'verified_buyer')}</p>
            </div>
          ))}
        </section>
        {similar.length > 0 && (
          <section className="related">
            <h2>{t(locale, 'similar_products')}</h2>
            <div className="grid">
              {similar.map((p) => <ProductCard key={p.id} product={p} locale={locale} icon={icons[p.categorySlug] ?? ''} />)}
            </div>
          </section>
        )}
        {fromShop.length > 0 && (
          <section className="related">
            <h2>
              {t(locale, 'more_from_shop').replace('{shop}', product.shop.name)}{' '}
              <Link className="small" href={`/${locale}/s/${product.shop.slug}`}>{t(locale, 'see_all')}</Link>
            </h2>
            <div className="grid">
              {fromShop.map((p) => <ProductCard key={p.id} product={p} locale={locale} icon={icons[p.categorySlug] ?? ''} />)}
            </div>
          </section>
        )}
        <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd).replace(/</g, '\\u003c') }} />
      </main>
      <Footer locale={locale} />
    </>
  );
}
