import { api, locale } from '@/lib/bo/api.ts';
import { requireSeller } from '@/lib/bo/seller.ts';
import { tb } from '@/lib/bo/i18n.ts';
import { attributesLabel } from '@/lib/bo/forms.ts';
import type { Page, SellerOrder } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { itemStatus, orderStatus, shortDate } from '@/components/bo/status.ts';
import { sellerOrderAction } from '../../actions.ts';

export default async function SellerOrdersPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const { user } = await requireSeller();
  const [l, flash] = [await locale(), await searchParams];
  const { data } = await api<Page<SellerOrder>>('GET', '/seller/orders');
  const path = '/vendedor/encomendas';
  return (
    <Shell user={user} locale={l} area="seller" path={path} title={tb(l, 'orders')} flash={flash}>
      {data.length === 0 && <p className="muted">{tb(l, 'no_orders')}</p>}
      <div className="bo-list">
        {data.map((o) => {
          const [label, tone] = orderStatus[o.status];
          const canConfirm = o.items.some((i) => i.status === 'pending');
          const canReady = !canConfirm && o.items.some((i) => i.status === 'confirmed');
          return (
            <article key={o.reference} className="bo-card">
              <header className="row">
                <div><strong className="mono">{o.reference}</strong> <Badge tone={tone}>{tb(l, label)}</Badge></div>
                <span className="small muted">{shortDate(o.created_at, l)} · {o.delivery_neighborhood}</span>
              </header>
              <ul className="bo-items">
                {o.items.map((i) => {
                  const [il, it] = itemStatus[i.status];
                  return (
                    <li key={i.id}>
                      <span>{i.quantity} × {i.product_name}{attributesLabel(i.variant_attributes) && ` · ${attributesLabel(i.variant_attributes)}`}</span>
                      <span>{fcfa(i.line_total)} <Badge tone={it}>{tb(l, il)}</Badge></span>
                    </li>
                  );
                })}
              </ul>
              <footer className="row">
                <span className="small">{tb(l, 'total')} {fcfa(o.shop_total)} · {tb(l, 'commission')} {fcfa(o.commission)} · <strong>{tb(l, 'net')} {fcfa(o.net)}</strong></span>
                {(canConfirm || canReady) && (
                  <form action={sellerOrderAction}>
                    <Back path={path} />
                    <input type="hidden" name="reference" value={o.reference} />
                    <button className="btn btn-primary btn-sm" name="action" value={canConfirm ? 'confirm' : 'ready'}>{tb(l, canConfirm ? 'confirm' : 'mark_ready')}</button>
                  </form>
                )}
              </footer>
            </article>
          );
        })}
      </div>
    </Shell>
  );
}
