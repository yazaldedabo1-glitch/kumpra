import Link from 'next/link';
import { fcfa } from '@/lib/format.ts';
import { type Locale, t } from '@/lib/i18n.ts';
import { type Product, inStock, priceFrom } from '@/lib/catalog.ts';
import { Icon } from './Icon.tsx';
import { Photo } from './Photo.tsx';

export function ProductCard({ product, locale, icon }: { product: Product; locale: Locale; icon: string }) {
  const compare = product.variants.find((v) => v.compareAtPrice)?.compareAtPrice;
  const several = new Set(product.variants.map((v) => v.price)).size > 1;
  return (
    <Link href={`/${locale}/p/${product.slug}`} className="card">
      <Photo product={product} icon={icon} thumb />
      <div className="card-body">
        <h3 className="card-title">{product.name}</h3>
        <p className="price">
          {several && <span className="from">{t(locale, 'from')} </span>}
          {fcfa(priceFrom(product))}
        </p>
        {compare ? <p className="compare">{fcfa(compare)}</p> : null}
        {!inStock(product) && <p className="badge-out">{t(locale, 'out_of_stock')}</p>}
        <p className="seller">
          <Icon name="check" size={13} /> {product.shop.name} · {product.shop.neighborhood}
        </p>
      </div>
    </Link>
  );
}
