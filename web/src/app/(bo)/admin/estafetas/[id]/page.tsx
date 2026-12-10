import Link from 'next/link';
import { notFound } from 'next/navigation';
import { ApiError, api, locale, requireUser } from '@/lib/bo/api.ts';
import { type BoKey, tb, tf } from '@/lib/bo/i18n.ts';
import type { CourierDetail, DeliveryStatus } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Badge, type Flash, Shell, Stat } from '@/components/bo/Shell.tsx';
import { shortDate } from '@/components/bo/status.ts';

const deliveryStatus: Record<DeliveryStatus, [BoKey, 'green' | 'yellow' | 'red' | 'grey' | 'blue']> = {
  pending: ['o_pending', 'yellow'], assigned: ['ds_assigned', 'yellow'], picked_up: ['ds_picked_up', 'blue'], delivered: ['ds_delivered', 'green'], failed: ['ds_failed', 'red'],
};
const whatsapp = (phone: string) => `https://wa.me/${phone.replace(/\D/g, '')}`;

/** Admin : fiche d'un livreur (charge, zones, courses en cours avec repère, caisse, historique). */
export default async function CourierPage({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash, { id }] = [await locale(), await searchParams, await params];
  let c: CourierDetail;
  try {
    c = (await api<{ data: CourierDetail }>('GET', `/admin/couriers/${Number(id)}`)).data;
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) notFound();
    throw e;
  }
  const path = `/admin/estafetas/${c.id}`;
  const s = c.stats;
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={c.name ?? c.phone} flash={flash}>
      <p className="bo-inline">
        <Link href="/admin/estafetas">← {tb(l, 'couriers')}</Link>
        <a className="btn btn-outline btn-sm" href={`tel:${c.phone}`}>{tb(l, 'call')} {c.phone}</a>
        <a className="btn btn-outline btn-sm" href={whatsapp(c.phone)} target="_blank" rel="noreferrer">WhatsApp</a>
      </p>

      <div className="bo-stats">
        <Stat label={tb(l, 'active_deliveries')} value={s.active} alert={s.active >= 5} />
        <Stat label={tb(l, 'to_collect')} value={fcfa(s.to_collect)} />
        <Stat label={tb(l, 'cash_in_hand')} value={fcfa(s.cash_in_hand)} href="/admin/caixa" alert={s.cash_in_hand > 0} />
        <Stat label={tb(l, 'delivered_today')} value={s.delivered_today} />
        <Stat label={tb(l, 'delivered_7d')} value={s.delivered_7d} />
        <Stat label={tb(l, 'delivered_total')} value={s.delivered_total} />
        <Stat label={tb(l, 'failed_total')} value={s.failed_total} alert={s.failed_total > 0} />
        <Stat label={tb(l, 'avg_time')} value={s.avg_minutes === null ? '—' : tf(l, 'minutes', { n: s.avg_minutes })} />
      </div>

      <section className="bo-card">
        <h2>{tb(l, 'zones')}</h2>
        {c.zones.length === 0 ? <p className="muted">{tb(l, 'no_active_runs')}</p>
          : <p className="bo-chips">{c.zones.map((z) => <span key={z.neighborhood} className="bo-badge blue">{z.neighborhood} · {z.count}</span>)}</p>}
      </section>

      <section className="bo-card">
        <h2>{tb(l, 'active_runs')} ({c.active.length})</h2>
        {c.active.length === 0 ? <p className="muted">{tb(l, 'no_active_runs')}</p> : (
          <div className="bo-list">
            {c.active.map((d) => {
              const [label, tone] = deliveryStatus[d.status];
              return (
                <article key={d.id} className="bo-run">
                  <header className="row"><strong>{d.reference}</strong> <Badge tone={tone}>{tb(l, label)}</Badge><span className="small muted">{shortDate(d.picked_up_at ?? d.assigned_at, l)}</span></header>
                  <p><strong>{d.neighborhood}</strong> · {d.landmark}</p>
                  <p className="small">{tb(l, 'pickup_from')} {d.shops.join(', ')} · {tb(l, 'to_collect')} <strong>{fcfa(d.cash_to_collect)}</strong></p>
                  <p className="bo-inline small">
                    <a href={`tel:${d.phone}`}>{tb(l, 'customer')} {d.phone}</a>
                    {d.latitude !== null && d.longitude !== null && <a href={`https://www.google.com/maps/search/?api=1&query=${d.latitude},${d.longitude}`} target="_blank" rel="noreferrer">{tb(l, 'map')}</a>}
                  </p>
                </article>
              );
            })}
          </div>
        )}
      </section>

      <section className="bo-card">
        <h2>{tb(l, 'recent_history')}</h2>
        {c.history.length === 0 ? <p className="muted">{tb(l, 'nothing_here')}</p> : (
          <div className="bo-scroll">
            <table className="bo-table">
              <thead><tr><th>{tb(l, 'date')}</th><th>{tb(l, 'reference')}</th><th>{tb(l, 'neighborhood')}</th><th>{tb(l, 'expected')}</th><th>{tb(l, 'collected')}</th><th /></tr></thead>
              <tbody>
                {c.history.map((h) => {
                  const [label, tone] = deliveryStatus[h.status];
                  return (
                    <tr key={h.id}>
                      <td className="small">{shortDate(h.at, l)}</td>
                      <td>{h.reference}<br /><Badge tone={tone}>{tb(l, label)}</Badge></td>
                      <td>{h.neighborhood}{h.failure_reason && <><br /><span className="small muted">{h.failure_reason}</span></>}</td>
                      <td className="num">{fcfa(h.cash_to_collect)}</td>
                      <td className="num">{h.cash_collected === null ? '—' : fcfa(h.cash_collected)}</td>
                      <td className="small">{h.status === 'delivered' && (h.reconciled_at ? tb(l, 'cash_handed') : <Badge tone="yellow">{tb(l, 'cash_not_handed')}</Badge>)}</td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </Shell>
  );
}
