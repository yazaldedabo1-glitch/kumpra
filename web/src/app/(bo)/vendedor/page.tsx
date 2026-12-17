import Link from 'next/link';
import { redirect } from 'next/navigation';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { getMyShop } from '@/lib/bo/seller.ts';
import { tb, tl } from '@/lib/bo/i18n.ts';
import type { Page, RestockLine, SellerOrder, SellerProduct } from '@/lib/bo/types.ts';
import { attributesLabel } from '@/lib/bo/forms.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, Badge, type Flash, Shell, Stat } from '@/components/bo/Shell.tsx';
import { shopStatus } from '@/components/bo/status.ts';
import { itemStatus, shortDate } from '@/components/bo/status.ts';
import { saveShop, sellerOrderAction } from '../actions.ts';

export default async function SellerHome({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser();
  const [l, flash, shop] = [await locale(), await searchParams, await getMyShop()];
  const path = '/vendedor';

  if (!shop && user.role === 'admin') redirect('/admin'); // l'admin n'a pas de boutique : son espace est /admin
  if (!shop) {
    return (
      <Shell user={user} locale={l} area="seller" path={path} title={tb(l, 'shop_request_title')} flash={flash}>
        <p className="muted">{tb(l, 'shop_request_text')}</p>
        <form action={saveShop} className="bo-form bo-card narrow">
          <Back path={path} />
          {/* étape suivante : la vérification d'identité */}
          <input type="hidden" name="_done" value="/vendedor/identidade" />
          <label>{tb(l, 'shop_name')}<input name="name" required minLength={2} maxLength={100} /></label>
          <label>{tb(l, 'neighborhood')}<input name="neighborhood" required placeholder="Bandim, Pluba, Cuntum…" /></label>
          <label>{tb(l, 'whatsapp')}<input name="whatsapp" type="tel" inputMode="tel" /></label>
          <label>{tb(l, 'description')}<textarea name="description" rows={3} /></label>
          <button className="btn btn-primary">{tb(l, 'send_request')}</button>
        </form>
      </Shell>
    );
  }

  const verified = shop.status === 'verified';
  const inReview = shop.status === 'pending' || shop.status === 'rejected';
  const needsIdentity = inReview && !shop.identity?.complete;
  const needsContract = !shop.contract?.current;
  const [orders, products, todo, restock] = await Promise.all([
    // l'API refuse ces listes (403) tant que la boutique n'est pas validée
    verified ? api<Page<SellerOrder>>('GET', '/seller/orders') : Promise.resolve<Page<SellerOrder>>({ data: [] }),
    verified ? api<Page<SellerProduct>>('GET', '/seller/products') : Promise.resolve<Page<SellerProduct>>({ data: [] }),
    verified ? api<Page<SellerOrder>>('GET', '/seller/orders?to_handle=1') : Promise.resolve(null),
    verified ? api<{ threshold: number; data: RestockLine[] }>('GET', '/seller/restock') : Promise.resolve(null),
  ]);
  const today = new Date().toDateString();
  const toConfirm = orders.data.filter((o) => o.items.some((i) => i.status === 'pending')).length;
  const earned = orders.data.filter((o) => o.status === 'delivered').reduce((s, o) => s + o.net, 0);
  const [label, tone] = shopStatus[shop.status];

  return (
    <Shell user={user} locale={l} area="seller" path={path} title={shop.name} flash={flash}>
      <p><Badge tone={tone}>{tb(l, label)}</Badge> <span className="muted">{shop.neighborhood}</span></p>
      {needsIdentity && <p className="bo-flash err bo-id-todo">{tb(l, 'id_todo')} <Link className="btn btn-primary btn-sm" href="/vendedor/identidade">{tb(l, 'id_start')}</Link></p>}
      {needsContract && (
        <p className="bo-flash err bo-id-todo">{tb(l, inReview || !shop.contract ? 'ct_todo' : 'ct_new_version')} <Link className="btn btn-primary btn-sm" href="/vendedor/contrato">{tb(l, 'ct_start')}</Link></p>
      )}
      {!needsIdentity && !needsContract && shop.status === 'pending' && <p className="bo-flash info">{tb(l, 'shop_pending_note')}</p>}
      {shop.status_reason && <p className="bo-flash err">{tl(l, 'reason')} {shop.status_reason}</p>}
      {todo && todo.data.length > 0 && (
        <section className="bo-section">
          <h2>{tb(l, 'seller_to_handle')} <small className="muted">· {todo.meta?.total ?? todo.data.length}</small></h2>
          <div className="bo-list">
            {todo.data.map((o) => {
              const canConfirm = o.items.some((i) => i.status === 'pending');
              const isToday = new Date(o.created_at).toDateString() === today;
              return (
                <article key={o.reference} className={`bo-card${isToday ? ' today' : ''}`}>
                  <header className="row">
                    <div><strong className="mono">{o.reference}</strong>{isToday && <> <Badge tone="blue">{tb(l, 'today')}</Badge></>}</div>
                    <span className="small muted">{shortDate(o.created_at, l)} · {o.delivery_neighborhood}</span>
                  </header>
                  <ul className="bo-items">
                    {o.items.map((i) => {
                      const [il, it] = itemStatus[i.status];
                      return (
                        <li key={i.id}>
                          <span>{i.quantity} × {i.product_name}{attributesLabel(i.variant_attributes) && ` · ${attributesLabel(i.variant_attributes)}`}</span>
                          <Badge tone={it}>{tb(l, il)}</Badge>
                        </li>
                      );
                    })}
                  </ul>
                  <footer className="row">
                    <span className="small">{tb(l, 'net')} <strong>{fcfa(o.net)}</strong></span>
                    <form action={sellerOrderAction}>
                      <Back path={path} />
                      <input type="hidden" name="reference" value={o.reference} />
                      <button className="btn btn-primary btn-sm" name="action" value={canConfirm ? 'confirm' : 'ready'}>{tb(l, canConfirm ? 'confirm' : 'mark_ready')}</button>
                    </form>
                  </footer>
                </article>
              );
            })}
          </div>
        </section>
      )}
      <div className="bo-stats">
        <Stat label={tb(l, 'to_confirm')} value={toConfirm} href="/vendedor/encomendas" />
        <Stat label={tb(l, 'orders')} value={orders.data.length} href="/vendedor/encomendas" />
        <Stat label={tb(l, 'products')} value={products.data.filter((p) => p.status !== 'archived').length} href="/vendedor/produtos" />
        <Stat label={tb(l, 'earned')} value={fcfa(earned)} href="/vendedor/receitas" />
        <Stat label={tb(l, 'fav_total')} value={products.data.reduce((s, p) => s + (p.favorites_count ?? 0), 0)} href="/vendedor/favoritos" />
      </div>
      <p><Link className="btn btn-primary" href="/vendedor/produtos/novo">{tb(l, 'new_product')}</Link></p>
      {restock && (
        <section className="bo-section">
          <h2>{tb(l, 'restock_title')} <small className="muted">· {restock.data.length}</small></h2>
          {restock.data.length === 0 ? (
            <p className="muted">{tb(l, 'restock_none')}</p>
          ) : (
            <table className="bo-table">
              <thead>
                <tr><th>{tb(l, 'restock_product')}</th><th>{tb(l, 'stock')}</th><th>{tb(l, 'sold_30d')}</th><th /></tr>
              </thead>
              <tbody>
                {restock.data.map((r) => (
                  <tr key={r.variant_id}>
                    <td>{r.product_name}{attributesLabel(r.attributes) && <span className="muted"> · {attributesLabel(r.attributes)}</span>}</td>
                    <td>{r.stock <= 0 ? <Badge tone="red">{tb(l, 'out_of_stock')}</Badge> : <strong className="bo-warn">{r.stock}</strong>}</td>
                    <td>{r.sold_30d}</td>
                    <td><Link className="btn btn-sm" href={`/vendedor/produtos/${r.product_id}`}>{tb(l, 'update_stock')}</Link></td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </section>
      )}
    </Shell>
  );
}
