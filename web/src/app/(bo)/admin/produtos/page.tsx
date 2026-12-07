import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import { attributesLabel } from '@/lib/bo/forms.ts';
import type { Page, SellerProduct } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { reviewProduct } from '../../actions.ts';

export default async function AdminProductsPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash] = [await locale(), await searchParams];
  const { data } = await api<Page<SellerProduct>>('GET', '/admin/products?status=pending_review');
  const path = '/admin/produtos';
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tb(l, 'pending_products')} flash={flash}>
      <p><Link className="btn btn-primary" href="/admin/produtos/novo">{tb(l, 'new_product')}</Link></p>
      {data.length === 0 && <p className="muted">{tb(l, 'nothing_here')}</p>}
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
              <Back path={path} />
              <input type="hidden" name="id" value={p.id} />
              <button className="btn btn-primary btn-sm" name="action" value="approve">{tb(l, 'approve')}</button>
              <input name="reason" placeholder={tb(l, 'reason')} aria-label={tb(l, 'reason')} maxLength={255} />
              <button className="btn btn-outline btn-sm" name="action" value="reject">{tb(l, 'reject')}</button>
            </form>
          </article>
        ))}
      </div>
    </Shell>
  );
}
