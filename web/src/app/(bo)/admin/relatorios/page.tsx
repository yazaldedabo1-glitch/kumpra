import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import type { Courier, Page, Shop } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { type Flash, Shell, Stat } from '@/components/bo/Shell.tsx';
import { PrintButton } from '@/components/bo/PrintButton.tsx';
import { dayDate, shortDate } from '@/components/bo/status.ts';
import { type Report, type ReportType, cellText, columns, statusText, filterQuery, isMoney, reportTypes, totalLabel, totals, tr } from '@/lib/bo/reports.ts';

type Search = Flash & Partial<Record<'tipo' | 'pagina' | 'from' | 'to' | 'shop_id' | 'courier_id' | 'payment_method' | 'status', string>>;

const statuses: Record<ReportType, string[]> = {
  sales: ['pending', 'confirmed', 'ready', 'delivered', 'cancelled', 'all'],
  deliveries: ['pending', 'assigned', 'picked_up', 'delivered', 'failed'],
  payouts: ['pending', 'paid'],
};
const dateColumns = new Set(['date', 'delivered_at', 'reconciled_at', 'paid_at']);
const dayColumns = new Set(['period_start', 'period_end']);

/** Admin : rapports financiers filtrables, export CSV (toutes les lignes) et impression en PDF. */
export default async function AdminReportsPage({ searchParams }: { searchParams: Promise<Search> }) {
  const user = await requireUser(['admin']);
  const [l, sp] = [await locale(), await searchParams];
  const type: ReportType = reportTypes.includes(sp.tipo as ReportType) ? (sp.tipo as ReportType) : 'sales';
  const query = filterQuery(sp);
  const page = Math.max(1, Number(sp.pagina) || 1);

  const [report, shopsPage, couriers] = await Promise.all([
    api<Report>('GET', `/admin/reports/${type}?${query}&per_page=50&page=${page}`),
    api<Page<Shop>>('GET', '/admin/shops?per_page=200'),
    type === 'payouts' ? Promise.resolve([] as Courier[]) : api<Courier[]>('GET', '/admin/couriers'),
  ]);
  const shops = [...shopsPage.data].sort((a, b) => a.name.localeCompare(b.name));
  const path = '/admin/relatorios';
  const here = (extra: Record<string, string | number>) => {
    const q = new URLSearchParams(query);
    q.set('tipo', type);
    for (const [k, v] of Object.entries(extra)) q.set(k, String(v));
    return `${path}?${q}`;
  };
  const cell = (key: string, value: string | number | null) => {
    if (value === null || value === '') return '—';
    if (dateColumns.has(key)) return shortDate(String(value).replace(' ', 'T') + (String(value).includes('Z') ? '' : 'Z'), l);
    if (dayColumns.has(key)) return dayDate(String(value).slice(0, 10), l);
    if (typeof value === 'number' && isMoney(key)) return fcfa(value);
    return cellText(l, value, key);
  };

  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tr(l, 'title')} flash={sp}>
      <nav className="bo-tabs bo-noprint">
        {reportTypes.map((t) => <Link key={t} href={`${path}?tipo=${t}`} className={t === type ? 'active' : undefined}>{tr(l, t)}</Link>)}
      </nav>

      <form method="get" action={path} className="bo-range bo-noprint">
        <input type="hidden" name="tipo" value={type} />
        <label>{tr(l, 'from')}<input type="date" name="from" defaultValue={sp.from} /></label>
        <label>{tr(l, 'to')}<input type="date" name="to" defaultValue={sp.to} /></label>
        <label>{tr(l, 'shop')}
          <select name="shop_id" defaultValue={sp.shop_id ?? ''}>
            <option value="">{tr(l, 'all_shops')}</option>
            {shops.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
          </select>
        </label>
        {type !== 'payouts' && <>
          <label>{tr(l, 'courier')}
            <select name="courier_id" defaultValue={sp.courier_id ?? ''}>
              <option value="">{tr(l, 'all_couriers')}</option>
              {couriers.map((c) => <option key={c.id} value={c.id}>{c.name ?? c.phone}</option>)}
            </select>
          </label>
          <label>{tr(l, 'payment_method')}
            <select name="payment_method" defaultValue={sp.payment_method ?? ''}>
              <option value="">{tr(l, 'all')}</option>
              <option value="cash_on_delivery">{tr(l, 'cash_on_delivery')}</option>
              <option value="orange_money">{tr(l, 'orange_money')}</option>
            </select>
          </label>
        </>}
        <label>{tr(l, 'status')}
          <select name="status" defaultValue={sp.status ?? ''}>
            <option value="">{type === 'sales' ? tr(l, 'not_cancelled') : tr(l, 'all')}</option>
            {statuses[type].map((s) => <option key={s} value={s}>{s === 'all' ? tr(l, 'all') : statusText(l, s)}</option>)}
          </select>
        </label>
        <button className="btn btn-primary btn-sm">{tr(l, 'filter')}</button>
      </form>

      <p className="bo-inline bo-noprint">
        <a className="btn btn-primary btn-sm" href={`${path}/csv?${new URLSearchParams([...query, ['tipo', type]])}`} download>{tr(l, 'csv')}</a>
        <PrintButton label={tr(l, 'pdf')} />
        <span className="small muted">{report.meta.total} {tr(l, 'lines')}</span>
      </p>
      <p className="bo-print-only small">
        {tr(l, type)} · {sp.from ? dayDate(sp.from, l) : '…'} → {sp.to ? dayDate(sp.to, l) : '…'}
        {sp.shop_id ? ` · ${shops.find((s) => String(s.id) === sp.shop_id)?.name ?? ''}` : ''}
      </p>

      <div className="bo-stats">
        {totals[type].map((k) => <Stat key={k} label={tr(l, totalLabel(k))} value={isMoney(k) ? fcfa(report.summary[k] ?? 0) : report.summary[k] ?? 0} />)}
      </div>

      {report.data.length === 0 ? <p className="muted">{tr(l, 'none')}</p> : (
        <div className="bo-scroll">
          <table className="bo-table bo-report">
            <thead><tr>{columns[type].map((c) => <th key={c}>{tr(l, c)}</th>)}</tr></thead>
            <tbody>
              {report.data.map((r, i) => <tr key={i}>{columns[type].map((c) => <td key={c} className={typeof r[c] === 'number' ? 'num' : undefined}>{cell(c, r[c] ?? null)}</td>)}</tr>)}
            </tbody>
          </table>
        </div>
      )}
      {report.meta.last_page > 1 && (
        <p className="bo-inline bo-noprint">
          {page > 1 && <Link href={here({ pagina: page - 1 })}>← {tr(l, 'previous')}</Link>}
          <span className="small muted">{page} / {report.meta.last_page}</span>
          {page < report.meta.last_page && <Link href={here({ pagina: page + 1 })}>{tr(l, 'next')} →</Link>}
        </p>
      )}
    </Shell>
  );
}
