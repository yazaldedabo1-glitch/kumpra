import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb, tf, type BoKey } from '@/lib/bo/i18n.ts';
import type { Dashboard } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { type Flash, Shell, Stat } from '@/components/bo/Shell.tsx';

const shift = (date: string, days: number) => new Date(Date.parse(`${date}T00:00:00Z`) + days * 86_400_000).toISOString().slice(0, 10);

/** « 45 min », « 3 h », « 2 d » : durée courte et lisible pour les retards. */
function duration(minutes: number): string {
  if (minutes < 60) return `${minutes} min`;
  if (minutes < 48 * 60) return `${Math.floor(minutes / 60)} h`;
  return `${Math.floor(minutes / 1440)} d`;
}

const LATE: Record<Dashboard['late'][number]['reason'], { key: BoKey; status: string }> = {
  seller: { key: 'late_seller', status: 'pending' },
  assign: { key: 'late_assign', status: 'confirmed' },
  delivery: { key: 'late_delivery', status: 'out_for_delivery' },
};

/** Tableau admin du jour : chiffres de la journée, travail en attente, retards et tendance sur 7 jours. */
export default async function AdminHome({ searchParams }: { searchParams: Promise<Flash & { dia?: string }> }) {
  const user = await requireUser(['admin']);
  const [l, query] = [await locale(), await searchParams];
  const asked = /^\d{4}-\d{2}-\d{2}$/.test(query.dia ?? '') ? query.dia : undefined;
  const { data: d } = await api<{ data: Dashboard }>('GET', `/admin/dashboard${asked ? `?date=${asked}` : ''}`);
  const isToday = !asked || asked === new Date().toISOString().slice(0, 10);
  const dateLabel = new Date(`${d.date}T12:00:00Z`).toLocaleDateString(l === 'fr' ? 'fr-FR' : 'pt-PT', { weekday: 'long', day: 'numeric', month: 'long' });
  const maxSales = Math.max(1, ...d.week.map((w) => w.sales));

  return (
    <Shell user={user} locale={l} area="admin" path="/admin" title={isToday ? tb(l, 'day_title') : dateLabel} flash={query}>
      <nav className="bo-daynav">
        <span className="muted">{dateLabel}</span>
        <Link className="btn btn-outline btn-sm" href={`/admin?dia=${shift(d.date, -1)}`}>{tb(l, 'day_previous')}</Link>
        {!isToday && <Link className="btn btn-outline btn-sm" href={`/admin?dia=${shift(d.date, 1)}`}>{tb(l, 'day_next')}</Link>}
        {!isToday && <Link className="btn btn-primary btn-sm" href="/admin">{tb(l, 'day_today')}</Link>}
      </nav>

      <h2>{tb(l, 'to_handle')}</h2>
      <div className="bo-stats">
        <Stat label={tb(l, 'waiting_seller')} value={d.now.waiting_seller} href="/admin/encomendas?status=pending" />
        <Stat label={tb(l, 'orders_to_assign')} value={d.now.to_assign} href="/admin/encomendas?status=confirmed" alert={d.now.to_assign > 0} />
        <Stat label={tb(l, 'on_the_way')} value={d.now.on_the_way} href="/admin/estafetas" />
        <Stat label={tb(l, 'cash_pending')} value={fcfa(d.now.cash_in_hand)} href="/admin/caixa" alert={d.now.cash_in_hand > 0} />
        <Stat label={tb(l, 'pending_shops')} value={d.now.pending_shops} href="/admin/lojas" alert={d.now.pending_shops > 0} />
        <Stat label={tb(l, 'pending_products')} value={d.now.pending_products} href="/admin/produtos" alert={d.now.pending_products > 0} />
        <Stat label={tb(l, 'low_reviews')} value={d.now.low_reviews} href="/admin/avaliacoes?notas=baixas" alert={d.now.low_reviews > 0} />
      </div>

      <section className="bo-card">
        <h2>{tb(l, 'late_title')}</h2>
        {d.late.length === 0 ? <p className="muted">{tb(l, 'late_none')}</p> : (
          <div className="bo-late">
            {d.late.map((o) => (
              <Link key={`${o.reason}-${o.reference}`} href={`/admin/encomendas?status=${LATE[o.reason].status}#${o.reference}`}>
                <strong>{o.reference}</strong>
                <span>{tb(l, LATE[o.reason].key)} · {fcfa(o.total)}</span>
                <span className="bo-badge red">{tf(l, 'late_since', { t: duration(o.minutes) })}</span>
              </Link>
            ))}
          </div>
        )}
      </section>

      <h2>{tb(l, 'day_figures')}</h2>
      <div className="bo-stats">
        <Stat label={tb(l, 'd_orders')} value={d.today.orders} hint={d.today.cancelled ? tf(l, 'd_cancelled', { n: d.today.cancelled }) : undefined} />
        <Stat label={tb(l, 'd_sales')} value={fcfa(d.today.sales)} />
        <Stat label={tb(l, 'd_commission')} value={fcfa(d.today.commission)} />
        <Stat label={tb(l, 'd_fees')} value={fcfa(d.today.delivery_fees)} />
        <Stat label={tb(l, 'd_delivered')} value={d.today.delivered} hint={d.today.failed ? tf(l, 'd_failed', { n: d.today.failed }) : undefined} />
        <Stat label={tb(l, 'd_cash')} value={fcfa(d.today.cash_collected)} />
      </div>

      <section className="bo-card">
        <h2>{tb(l, 'week_title')}</h2>
        <div className="bo-week">
          {d.week.map((w) => (
            <Link key={w.date} href={`/admin?dia=${w.date}`} className={`bo-week-row${w.date === d.date ? ' current' : ''}`} style={{ textDecoration: 'none' }}>
              <span>{new Date(`${w.date}T12:00:00Z`).toLocaleDateString(l === 'fr' ? 'fr-FR' : 'pt-PT', { weekday: 'short', day: 'numeric' })}</span>
              <span className="bo-week-bar"><span style={{ width: `${Math.round((w.sales / maxSales) * 100)}%` }} /></span>
              <span className="small">{fcfa(w.sales)} · {tf(l, 'week_orders', { n: w.orders })}</span>
            </Link>
          ))}
        </div>
      </section>
    </Shell>
  );
}
