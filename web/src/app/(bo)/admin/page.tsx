import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb, tf, type BoKey } from '@/lib/bo/i18n.ts';
import type { Dashboard } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Icon } from '@/components/Icon.tsx';
import { type Flash, Shell, Stat } from '@/components/bo/Shell.tsx';

const shift = (date: string, days: number) => new Date(Date.parse(`${date}T00:00:00Z`) + days * 86_400_000).toISOString().slice(0, 10);
const isDate = (v?: string): v is string => /^\d{4}-\d{2}-\d{2}$/.test(v ?? '');
/** Dernier jour du mois « 2026-12 ». */
const monthEnd = (month: string) => new Date(Date.UTC(Number(month.slice(0, 4)), Number(month.slice(5, 7)), 0)).toISOString().slice(0, 10);

/** Raccourcis de période (Bissau = UTC : la date du jour est la date UTC). */
function presets(today: string): { key: BoKey; href: string; from: string; to: string }[] {
  const month = today.slice(0, 7);
  const lastMonth = shift(`${month}-01`, -1).slice(0, 7);
  return [
    { key: 'day_title', href: '/admin', from: today, to: today },
    { key: 'range_yesterday', href: `/admin?dia=${shift(today, -1)}`, from: shift(today, -1), to: shift(today, -1) },
    { key: 'range_7', href: `/admin?de=${shift(today, -6)}&ate=${today}`, from: shift(today, -6), to: today },
    { key: 'range_30', href: `/admin?de=${shift(today, -29)}&ate=${today}`, from: shift(today, -29), to: today },
    { key: 'range_month', href: `/admin?de=${month}-01&ate=${today}`, from: `${month}-01`, to: today },
    { key: 'range_last_month', href: `/admin?de=${lastMonth}-01&ate=${monthEnd(lastMonth)}`, from: `${lastMonth}-01`, to: monthEnd(lastMonth) },
  ];
}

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

/**
 * Tableau admin : chiffres d'un jour (?dia=) ou d'une période (?de=…&ate=…), travail en attente,
 * retards et graphique des ventes.
 */
export default async function AdminHome({ searchParams }: { searchParams: Promise<Flash & { dia?: string; de?: string; ate?: string }> }) {
  const user = await requireUser(['admin']);
  const [l, query] = [await locale(), await searchParams];
  const today = new Date().toISOString().slice(0, 10);
  // période : deux dates (dans n'importe quel ordre) ; une seule date ou deux fois la même : un jour
  let [from, to] = isDate(query.de) && isDate(query.ate) ? [query.de, query.ate].sort() : [undefined, undefined];
  const single = from === undefined || from === to ? (from ?? (isDate(query.dia) ? query.dia : isDate(query.de) ? query.de : isDate(query.ate) ? query.ate : undefined)) : undefined;
  if (from === to) [from, to] = [undefined, undefined];
  const qs = from && to ? `?from=${from}&to=${to}` : single ? `?date=${single}` : '';
  const { data: d } = await api<{ data: Dashboard }>('GET', `/admin/dashboard${qs}`);
  const range = d.from !== d.to;
  const isToday = !range && d.date === today;
  const loc = l === 'fr' ? 'fr-FR' : 'pt-PT';
  const fmt = (date: string, opts: Intl.DateTimeFormatOptions) => new Date(`${date}T12:00:00Z`).toLocaleDateString(loc, opts);
  const dateLabel = range
    ? `${fmt(d.from, { day: 'numeric', month: 'short', year: d.from.slice(0, 4) === d.to.slice(0, 4) ? undefined : 'numeric' })} – ${fmt(d.to, { day: 'numeric', month: 'short', year: 'numeric' })}`
    : fmt(d.date, { weekday: 'long', day: 'numeric', month: 'long' });
  const maxSales = Math.max(1, ...d.week.map((w) => w.sales));
  const monthly = d.series_unit === 'month';
  const chartTitle = !range ? tb(l, 'week_title') : tb(l, monthly ? 'period_months' : 'period_days');
  // un libellé sur deux, trois… quand le graphique a beaucoup de barres
  const labelEvery = Math.max(1, Math.ceil(d.week.length / 10));
  const hour = new Date().getUTCHours();
  const greeting = tb(l, hour < 12 ? 'greet_morning' : hour < 19 ? 'greet_afternoon' : 'greet_evening');
  const firstName = (user.name ?? '').trim().split(/\s+/)[0];
  const finished = d.today.delivered + d.today.failed;
  const rate = finished ? Math.round((d.today.delivered / finished) * 100) : null;

  return (
    <Shell
      user={user} locale={l} area="admin" path="/admin" flash={query}
      title={isToday ? (firstName ? `${greeting}, ${firstName}` : greeting) : dateLabel}
      subtitle={isToday ? `${tb(l, 'day_title')} · ${dateLabel}` : undefined}
    >
      <div className="bo-period">
        {!range && (
          <span className="bo-period-day">
            <Link className="bo-period-arrow" href={`/admin?dia=${shift(d.date, -1)}`} title={tb(l, 'day_previous')} aria-label={tb(l, 'day_previous')}>‹</Link>
            <span className="bo-period-date">{fmt(d.date, { weekday: 'short', day: 'numeric', month: 'short' })}</span>
            {isToday
              ? <span className="bo-period-arrow off" aria-hidden="true">›</span>
              : <Link className="bo-period-arrow" href={`/admin?dia=${shift(d.date, 1)}`} title={tb(l, 'day_next')} aria-label={tb(l, 'day_next')}>›</Link>}
          </span>
        )}
        <nav className="bo-seg" aria-label={tb(l, 'range_label')}>
          {presets(today).map((p) => {
            const on = p.from === d.from && p.to === d.to;
            return <Link key={p.key} href={p.href} className={on ? 'on' : undefined} aria-current={on ? 'page' : undefined}>{tb(l, p.key)}</Link>;
          })}
        </nav>
        <details className="bo-period-custom" open={range && !presets(today).some((p) => p.from === d.from && p.to === d.to) ? true : undefined}>
          <summary>{tb(l, 'range_custom')}</summary>
          <form method="get" action="/admin">
            <label>{tb(l, 'range_from')} <input type="date" name="de" defaultValue={d.from} max={today} required /></label>
            <label>{tb(l, 'range_to')} <input type="date" name="ate" defaultValue={d.to} max={today} required /></label>
            <button className="btn btn-primary btn-sm" type="submit">{tb(l, 'range_apply')}</button>
          </form>
        </details>
      </div>

      <h2>{range ? `${tb(l, 'period_figures')} · ${dateLabel}` : tb(l, 'day_figures')}</h2>
      <div className="bo-stats">
        <Stat icon="cart" tone={1} label={tb(l, 'd_orders')} value={d.today.orders} hint={d.today.cancelled ? tf(l, 'd_cancelled', { n: d.today.cancelled }) : undefined} />
        <Stat icon="trend" tone={2} label={tb(l, 'd_sales')} value={fcfa(d.today.sales)} />
        <Stat icon="percent" tone={3} label={tb(l, 'd_commission')} value={fcfa(d.today.commission)} />
        <Stat icon="moto" tone={4} label={tb(l, 'd_fees')} value={fcfa(d.today.delivery_fees)} />
        <Stat icon="check" tone={1} label={tb(l, 'd_delivered')} value={d.today.delivered} hint={d.today.failed ? tf(l, 'd_failed', { n: d.today.failed }) : undefined} />
        <Stat icon="cash" tone={2} label={tb(l, 'd_cash')} value={fcfa(d.today.cash_collected)} />
      </div>

      <div className="bo-dash-grid">
        <section className="bo-card">
          <h2>{chartTitle}</h2>
          <div className="bo-bars" style={{ ['--n' as string]: d.week.length }}>
            {d.week.map((w, i) => {
              const label = monthly ? fmt(`${w.date}-15`, { month: 'short' }) : fmt(w.date, !range ? { weekday: 'short' } : d.week.length > 10 ? { day: 'numeric' } : { day: 'numeric', month: 'short' });
              const full = monthly ? fmt(`${w.date}-15`, { month: 'long', year: 'numeric' }) : fmt(w.date, { weekday: 'short', day: 'numeric', month: 'short' });
              return (
                <Link
                  key={w.date}
                  href={monthly ? `/admin?de=${w.date}-01&ate=${monthEnd(w.date) < today ? monthEnd(w.date) : today}` : `/admin?dia=${w.date}`}
                  className={`bo-bar${!range && w.date === d.date ? ' current' : ''}`}
                  title={`${full} · ${fcfa(w.sales)} · ${tf(l, 'week_orders', { n: w.orders })}`}
                >
                  <span className="bo-bar-col"><span style={{ height: `${Math.max(2, Math.round((w.sales / maxSales) * 100))}%` }} /></span>
                  <span className="bo-bar-label">{i % labelEvery === 0 ? label : '\u00a0'}</span>
                </Link>
              );
            })}
          </div>
        </section>

        <section className="bo-card bo-rate">
          <h2>{tb(l, 'delivery_rate')}</h2>
          {rate === null ? <p className="muted">{tb(l, 'delivery_rate_none')}</p> : (
            <div className="bo-ring" style={{ ['--p' as string]: rate }} role="img" aria-label={`${tb(l, 'delivery_rate')} ${rate}%`}>
              <span>{rate}%</span>
            </div>
          )}
          <dl className="bo-rate-figures">
            <div><dt>{tb(l, 'd_delivered')}</dt><dd>{d.today.delivered}</dd></div>
            <div><dt>{tb(l, 'd_failed_short')}</dt><dd>{d.today.failed}</dd></div>
            <div><dt>{tb(l, 'd_cash')}</dt><dd>{fcfa(d.today.cash_collected)}</dd></div>
          </dl>
        </section>
      </div>

      <h2>{tb(l, 'to_handle')}</h2>
      <div className="bo-stats">
        <Stat icon="clock" tone={2} label={tb(l, 'waiting_seller')} value={d.now.waiting_seller} href="/admin/encomendas?status=pending" />
        <Stat icon="box" tone={1} label={tb(l, 'orders_to_assign')} value={d.now.to_assign} href="/admin/encomendas?status=confirmed" alert={d.now.to_assign > 0} />
        <Stat icon="moto" tone={4} label={tb(l, 'on_the_way')} value={d.now.on_the_way} href="/admin/estafetas" />
        <Stat icon="cash" tone={2} label={tb(l, 'cash_pending')} value={fcfa(d.now.cash_in_hand)} href="/admin/caixa" alert={d.now.cash_in_hand > 0} />
        <Stat icon="store" tone={1} label={tb(l, 'pending_shops')} value={d.now.pending_shops} href="/admin/lojas" alert={d.now.pending_shops > 0} />
        <Stat icon="tag" tone={4} label={tb(l, 'pending_products')} value={d.now.pending_products} href="/admin/produtos?estado=pending_review" alert={d.now.pending_products > 0} />
        <Stat icon="star" tone={3} label={tb(l, 'low_reviews')} value={d.now.low_reviews} href="/admin/avaliacoes?notas=baixas" alert={d.now.low_reviews > 0} />
      </div>

      <section className="bo-card">
        <h2><Icon name="alert" size={18} className="bo-h-icon" />{tb(l, 'late_title')}</h2>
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
    </Shell>
  );
}
