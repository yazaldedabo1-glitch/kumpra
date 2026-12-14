import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb, tf, tl } from '@/lib/bo/i18n.ts';
import { attributesLabel } from '@/lib/bo/forms.ts';
import type { AdminOrder, Courier, OrderStatus, Page } from '@/lib/bo/types.ts';
import { durationRange, fcfa } from '@/lib/format.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { hourOf, orderStatus, shortDate } from '@/components/bo/status.ts';
import { assignCourier, cancelOrder, setOrderEta } from '../../actions.ts';

/** Délais proposés pour prévenir le client d'un retard ou d'une avance (minutes à partir de maintenant). */
const etaWindows: [number, number][] = [[15, 30], [30, 60], [60, 120], [120, 180], [180, 300], [1440, 1800]];

const filters: (OrderStatus | '')[] = ['', 'pending', 'confirmed', 'preparing', 'out_for_delivery', 'delivered', 'cancelled'];

export default async function AdminOrdersPage({ searchParams }: { searchParams: Promise<Flash & { status?: string }> }) {
  const user = await requireUser(['admin']);
  const [l, sp] = [await locale(), await searchParams];
  const status = (filters.includes(sp.status as OrderStatus) ? sp.status : '') as OrderStatus | '';
  const [{ data }, couriers] = await Promise.all([
    api<Page<AdminOrder>>('GET', `/admin/orders${status ? `?status=${status}` : ''}`),
    api<Courier[]>('GET', '/admin/couriers'),
  ]);
  const path = '/admin/encomendas';
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tb(l, 'orders')} flash={sp}>
      <nav className="bo-tabs">
        {filters.map((f) => <Link key={f || 'all'} href={`${path}?status=${f}`} className={f === status ? 'active' : undefined}>{f ? tb(l, orderStatus[f][0]) : tb(l, 'all')}</Link>)}
      </nav>
      {data.length === 0 && <p className="muted">{tb(l, 'nothing_here')}</p>}
      <div className="bo-list">
        {data.map((o) => {
          const [label, tone] = orderStatus[o.status];
          return (
            <article key={o.reference} id={o.reference} className="bo-card">
              <header className="row">
                <div><strong className="mono">{o.reference}</strong> <Badge tone={tone}>{tb(l, label)}</Badge></div>
                <span className="small muted">{shortDate(o.created_at, l)}</span>
              </header>
              <p className="small"><strong>{tl(l, 'customer')}</strong> {o.customer?.name ?? '—'} · {o.delivery_address.phone}<br />
                <strong>{tl(l, 'address')}</strong> {o.delivery_address.neighborhood} · {o.delivery_address.landmark}</p>
              <ul className="bo-items">
                {o.shops.flatMap((s) => s.items.map((i) => (
                  <li key={i.id}><span>{s.shop.name} · {i.quantity} × {i.product_name}{attributesLabel(i.attributes) && ` · ${attributesLabel(i.attributes)}`}</span><span>{fcfa(i.line_total)}</span></li>
                )))}
              </ul>
              <p className="small">{tb(l, 'total')} <strong>{fcfa(o.total)}</strong>{o.delivery?.courier ? ` · ${tl(l, 'courier')} ${o.delivery.courier.name}` : ''}{o.cancellation_reason ? ` · ${tl(l, 'reason')} ${o.cancellation_reason}` : ''}</p>
              {o.eta && (
                <p className="small"><strong>{tl(l, 'eta_label')}</strong> {tf(l, 'eta_between', { from: hourOf(o.eta.from, l), to: hourOf(o.eta.to, l) })}</p>
              )}
              <div className="bo-inline">
                {o.eta && (
                  <form action={setOrderEta} className="bo-inline">
                    <Back path={status ? `${path}?status=${status}` : path} />
                    <input type="hidden" name="reference" value={o.reference} />
                    <select name="window" required aria-label={tb(l, 'eta_set')} defaultValue="">
                      <option value="" disabled>{tb(l, 'eta_set')}</option>
                      {etaWindows.map(([a, b]) => <option key={a} value={`${a}-${b}`}>{durationRange(a, b)}</option>)}
                    </select>
                    <button className="btn btn-outline btn-sm">{tb(l, 'eta_update')}</button>
                  </form>
                )}
                {o.status === 'confirmed' && (
                  <form action={assignCourier} className="bo-inline">
                    <Back path={status ? `${path}?status=${status}` : path} />
                    <input type="hidden" name="reference" value={o.reference} />
                    <select name="courier_id" required aria-label={tb(l, 'choose_courier')} defaultValue="">
                      <option value="" disabled>{tb(l, 'choose_courier')}</option>
                      {couriers.map((c) => <option key={c.id} value={c.id}>{c.name ?? c.phone} ({c.active_deliveries})</option>)}
                    </select>
                    <button className="btn btn-primary btn-sm">{tb(l, 'assign')}</button>
                  </form>
                )}
                {['pending', 'confirmed', 'preparing'].includes(o.status) && (
                  <form action={cancelOrder} className="bo-inline">
                    <Back path={status ? `${path}?status=${status}` : path} />
                    <input type="hidden" name="reference" value={o.reference} />
                    <input name="reason" required placeholder={tb(l, 'reason')} aria-label={tb(l, 'reason')} maxLength={255} />
                    <button className="btn btn-outline btn-sm">{tb(l, 'cancel_order')}</button>
                  </form>
                )}
              </div>
            </article>
          );
        })}
      </div>
    </Shell>
  );
}
