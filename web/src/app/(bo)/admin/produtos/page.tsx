import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb, tf } from '@/lib/bo/i18n.ts';
import { attributesLabel } from '@/lib/bo/forms.ts';
import type { Page, ProductStatus, SellerProduct, Shop } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { productStatus } from '@/components/bo/status.ts';
import { reviewProduct } from '../../actions.ts';

const PATH = '/admin/produtos';
const states: (ProductStatus | '')[] = ['', 'pending_review', 'active', 'draft', 'rejected', 'archived'];

type Search = Flash & { loja?: string; estado?: string; q?: string; pagina?: string };

/**
 * Admin : tous les produits, filtrés par boutique, statut et nom.
 * « Por verificar » garde la file de modération (approuver / recusar).
 */
export default async function AdminProductsPage({ searchParams }: { searchParams: Promise<Search> }) {
  const user = await requireUser(['admin']);
  const [l, sp] = [await locale(), await searchParams];
  const status = states.includes(sp.estado as ProductStatus) ? (sp.estado as ProductStatus | '') : '';
  const shopId = Number(sp.loja) || 0;
  const q = (sp.q ?? '').trim().slice(0, 100);
  const pageNo = Math.max(1, Number(sp.pagina) || 1);

  const params = new URLSearchParams({ per_page: '30', page: String(pageNo) });
  if (status) params.set('status', status);
  if (shopId) params.set('shop_id', String(shopId));
  if (q) params.set('q', q);
  const [{ data, meta }, shopsPage] = await Promise.all([
    api<Page<SellerProduct>>('GET', `/admin/products?${params}`),
    api<Page<Shop>>('GET', '/admin/shops?per_page=200'),
  ]);
  const shops = [...shopsPage.data].sort((a, b) => a.name.localeCompare(b.name));
  const shop = shops.find((s) => s.id === shopId);
  const link = (change: Partial<Record<'loja' | 'estado' | 'q' | 'pagina', string | number>>) => {
    const u = new URLSearchParams();
    const next = { loja: shopId || '', estado: status, q, ...change };
    for (const [k, v] of Object.entries(next)) if (v) u.set(k, String(v));
    return u.size ? `${PATH}?${u}` : PATH;
  };
  const here = link({ pagina: pageNo > 1 ? pageNo : '' });
  const stock = (p: SellerProduct) => p.variants.reduce((t, v) => t + (v.stock ?? 0), 0);

  return (
    <Shell user={user} locale={l} area="admin" path={PATH} title={shop ? `${tb(l, 'products')} · ${shop.name}` : tb(l, 'products')} flash={sp}>
      <div className="bo-period">
        <form method="get" action={PATH} className="bo-findbar">
          {status && <input type="hidden" name="estado" value={status} />}
          <select name="loja" defaultValue={shopId || ''} aria-label={tb(l, 'shop')}>
            <option value="">{tb(l, 'all_shops')}</option>
            {shops.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
          </select>
          <input type="search" name="q" defaultValue={q} placeholder={tb(l, 'search_product')} aria-label={tb(l, 'search_product')} maxLength={100} />
          <button className="btn btn-primary btn-sm">{tb(l, 'range_apply')}</button>
        </form>
        {shop?.status === 'verified' && <Link className="bo-chip" href={`/admin/produtos/novo?loja=${shop.id}`}>+ {tb(l, 'new_product')}</Link>}
        <Link className="bo-chip" href={shop?.status === 'verified' ? `/admin/produtos/importar?loja=${shop.id}` : '/admin/produtos/importar'}>⇪ {tb(l, 'import_products')}</Link>
      </div>
      <div className="bo-period">
        <nav className="bo-seg" aria-label={tb(l, 'status')}>
          {states.map((s) => (
            <Link key={s || 'all'} href={link({ estado: s })} className={s === status ? 'on' : undefined} aria-current={s === status ? 'page' : undefined}>
              {s ? tb(l, productStatus[s][0]) : tb(l, 'all_states')}
            </Link>
          ))}
        </nav>
        <span className="small muted">{tf(l, 'products_count', { n: meta?.total ?? data.length })}</span>
      </div>
      {shop && shop.status !== 'verified' && <p className="small">{tb(l, 'shop_not_verified_yet')}</p>}

      {data.length === 0 && <p className="muted">{tb(l, 'nothing_here')}</p>}

      {status === 'pending_review' ? (
        <div className="bo-list">
          {data.map((p) => (
            <article key={p.id} className="bo-card">
              <header className="row"><strong>{p.name}</strong><span className="small muted">{p.shop?.name} · {p.category?.name}</span></header>
              {p.description && <p className="small muted">{p.description}</p>}
              <ul className="bo-items">
                {p.variants.map((v, i) => <li key={v.id ?? i}><span>{attributesLabel(v.attributes) || '—'}</span><span>{fcfa(v.price)} · {tb(l, 'stock')} {v.stock}</span></li>)}
              </ul>
              <div className="bo-photos">
                {p.images.map((img) => (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img key={img.id} src={img.thumb_url} alt="" width={96} height={96} />
                ))}
              </div>
              <form action={reviewProduct} className="bo-inline">
                <Back path={here} />
                <input type="hidden" name="id" value={p.id} />
                <button className="btn btn-primary btn-sm" name="action" value="approve">{tb(l, 'approve')}</button>
                <input name="reason" placeholder={tb(l, 'reason')} aria-label={tb(l, 'reason')} maxLength={255} />
                <button className="btn btn-outline btn-sm" name="action" value="reject">{tb(l, 'reject')}</button>
                <Link className="small" href={`${PATH}/${p.id}`}>{tb(l, 'edit')}</Link>
              </form>
            </article>
          ))}
        </div>
      ) : data.length > 0 && (
        <div className="bo-scroll">
          <table className="bo-table bo-products">
            <thead><tr>
              <th /><th>{tb(l, 'name')}</th>{!shop && <th>{tb(l, 'shop')}</th>}<th>{tb(l, 'category')}</th>
              <th className="num">{tb(l, 'price')}</th><th className="num">{tb(l, 'stock')}</th><th />
            </tr></thead>
            <tbody>
              {data.map((p) => {
                const [label, tone] = productStatus[p.status];
                const thumb = p.images[0]?.thumb_url;
                return (
                  <tr key={p.id}>
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <td className="bo-thumb">{thumb ? <img src={thumb} alt="" width={44} height={44} /> : <span />}</td>
                    <td><strong>{p.name}</strong><br /><Badge tone={tone}>{tb(l, label)}</Badge>{p.status_reason ? <span className="small muted"> {p.status_reason}</span> : null}</td>
                    {!shop && <td>{p.shop ? <Link href={link({ loja: p.shop.id, pagina: '' })}>{p.shop.name}</Link> : '—'}</td>}
                    <td>{p.category?.name ?? '—'}</td>
                    <td className="num">{p.price_from !== null ? fcfa(p.price_from) : '—'}</td>
                    <td className={`num${stock(p) === 0 ? ' bo-out' : ''}`}>{stock(p)}</td>
                    <td><Link href={`${PATH}/${p.id}`}>{tb(l, 'edit')}</Link></td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}

      {meta && meta.last_page > 1 && (
        <p className="bo-inline">
          {pageNo > 1 && <Link href={link({ pagina: pageNo - 1 })}>← {tb(l, 'previous')}</Link>}
          <span className="small muted">{pageNo} / {meta.last_page}</span>
          {pageNo < meta.last_page && <Link href={link({ pagina: pageNo + 1 })}>{tb(l, 'next')} →</Link>}
        </p>
      )}
    </Shell>
  );
}
