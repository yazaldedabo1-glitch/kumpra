import { api, locale } from '@/lib/bo/api.ts';
import { requireSeller } from '@/lib/bo/seller.ts';
import { tb, tf } from '@/lib/bo/i18n.ts';
import type { Page, SellerProduct } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { productStatus } from '@/components/bo/status.ts';
import { endPromotion, promoteProduct } from '../../actions.ts';

const PATH = '/vendedor/favoritos';
const DISCOUNTS = [5, 10, 15, 20, 25, 30, 40, 50];

/** Produits mis en favori par les clients (nombre seulement, jamais qui), avec une promotion en un clic. */
export default async function FavoritesPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const { user } = await requireSeller();
  const [l, flash] = [await locale(), await searchParams];
  const { data } = await api<Page<SellerProduct>>('GET', '/seller/products?favorited=1&per_page=100');
  return (
    <Shell user={user} locale={l} area="seller" path={PATH} title={tb(l, 'fav_nav')} flash={flash}>
      <p className="muted">{tb(l, 'fav_intro')}</p>
      {data.length === 0 && <p className="muted">{tb(l, 'fav_none')}</p>}
      {data.map((p) => {
        const fans = p.favorites_count ?? 0;
        const onPromo = p.variants.some((v) => v.compare_at_price !== null);
        const was = Math.min(...p.variants.map((v) => v.compare_at_price ?? v.price));
        return (
          <div key={p.id} className="bo-card bo-fav">
            <div className="bo-fav-head">
              {/* eslint-disable-next-line @next/next/no-img-element */}
              {p.images[0] ? <img src={p.images[0].thumb_url} alt="" width={56} height={56} /> : <span className="bo-fav-img" />}
              <div className="bo-fav-name">
                <strong>{p.name}</strong>
                <span>
                  {p.price_from !== null && fcfa(p.price_from)}
                  {onPromo && <> <s className="muted">{fcfa(was)}</s> <Badge tone="yellow">{tb(l, 'fav_on_promo')}</Badge></>}
                  {p.status !== 'active' && <> <Badge tone={productStatus[p.status][1]}>{tb(l, productStatus[p.status][0])}</Badge></>}
                </span>
              </div>
              <span className="bo-fav-count" title={tf(l, 'fav_count', { n: fans })}>♥ {fans}</span>
            </div>
            <p className="small muted">{tf(l, 'fav_count', { n: fans })}</p>
            <div className="bo-inline">
              <form action={promoteProduct} className="bo-fav-form">
                <Back path={PATH} />
                <input type="hidden" name="id" value={p.id} />
                <label>{tb(l, 'fav_discount')}
                  <select name="percent" defaultValue="10">
                    {DISCOUNTS.map((d) => <option key={d} value={d}>−{d} %{p.price_from !== null ? ` → ${fcfa(Math.round((was * (100 - d)) / 100 / 50) * 50)}` : ''}</option>)}
                  </select>
                </label>
                <button className="btn btn-primary">{tb(l, 'fav_apply')}</button>
              </form>
              {onPromo && (
                <form action={endPromotion}>
                  <Back path={PATH} />
                  <input type="hidden" name="id" value={p.id} />
                  <button className="btn btn-outline">{tb(l, 'fav_end')}</button>
                </form>
              )}
            </div>
            <p className="small muted">{tf(l, 'fav_apply_hint', { n: fans })}</p>
          </div>
        );
      })}
    </Shell>
  );
}
