import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { CashDay, CashDelivery, Page } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { shortDate } from '@/components/bo/status.ts';
import { reconcileCash, reconcileCashDay } from '../../actions.ts';

const isDate = (v?: string) => (v && /^\d{4}-\d{2}-\d{2}$/.test(v) ? v : undefined);

export default async function CashPage({ searchParams }: { searchParams: Promise<Flash & { de?: string; ate?: string }> }) {
  const user = await requireUser(['admin']);
  const [l, flash] = [await locale(), await searchParams];
  const range = new URLSearchParams();
  if (isDate(flash.de)) range.set('from', flash.de!);
  if (isDate(flash.ate)) range.set('to', flash.ate!);
  const [{ data }, daily] = await Promise.all([
    api<Page<CashDelivery>>('GET', '/admin/deliveries/pending-cash'),
    api<{ from: string; to: string; data: CashDay[] }>('GET', `/admin/cash/daily${range.size ? `?${range}` : ''}`),
  ]);
  const path = `/admin/caixa${range.size ? `?de=${daily.from}&ate=${daily.to}` : ''}`;
  const dayLabel = (day: string) => new Date(`${day}T12:00:00Z`).toLocaleDateString(l === 'fr' ? 'fr-FR' : 'pt-PT', { weekday: 'short', day: '2-digit', month: 'short', timeZone: 'Africa/Bissau' });
  const sum = (k: 'deliveries' | 'expected' | 'collected' | 'difference' | 'pending_amount') => daily.data.reduce((t, r) => t + r[k], 0);
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tb(l, 'cash')} flash={flash}>
      <section className="bo-section">
        <h2>{tb(l, 'cash_by_day')}</h2>
        <form method="get" action="/admin/caixa" className="bo-inline-form">
          <label>{tb(l, 'range_from')} <input type="date" name="de" defaultValue={daily.from} /></label>
          <label>{tb(l, 'range_to')} <input type="date" name="ate" defaultValue={daily.to} /></label>
          <button className="btn btn-sm" type="submit">{tb(l, 'range_apply')}</button>
        </form>
        {daily.data.length === 0 ? (
          <p className="muted">{tb(l, 'nothing_here')}</p>
        ) : (
          <table className="bo-table" data-testid="cash-daily">
            <thead><tr><th>{tb(l, 'date')}</th><th>{tb(l, 'courier')}</th><th>{tb(l, 'deliveries_n')}</th><th>{tb(l, 'expected')}</th><th>{tb(l, 'collected')}</th><th>{tb(l, 'difference')}</th><th>{tb(l, 'to_receive')}</th><th /></tr></thead>
            <tbody>
              {daily.data.map((r) => (
                <tr key={`${r.day}-${r.courier?.id ?? 0}`} className={r.difference < 0 ? 'bo-row-alert' : undefined}>
                  <td>{dayLabel(r.day)}</td>
                  <td>{r.courier?.name ?? r.courier?.phone ?? '—'}</td>
                  <td>{r.deliveries}</td>
                  <td>{fcfa(r.expected)}</td>
                  <td>{fcfa(r.collected)}</td>
                  <td>{r.difference === 0 ? '—' : <strong className={r.difference < 0 ? 'bo-neg' : 'bo-warn'}>{r.difference > 0 ? '+' : '−'}{fcfa(Math.abs(r.difference))}</strong>}</td>
                  <td>{r.pending_deliveries > 0 ? fcfa(r.pending_amount) : <Badge tone="green">{tb(l, 'cash_received')}</Badge>}</td>
                  <td>
                    {r.pending_deliveries > 0 && r.courier && (
                      <form action={reconcileCashDay}>
                        <Back path={path} />
                        <input type="hidden" name="courier_id" value={r.courier.id} />
                        <input type="hidden" name="day" value={r.day} />
                        <button className="btn btn-primary btn-sm">{tb(l, 'receive_day')}</button>
                      </form>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
            <tfoot>
              <tr>
                <th colSpan={2}>{tb(l, 'total')}</th><th>{sum('deliveries')}</th><th>{fcfa(sum('expected'))}</th><th>{fcfa(sum('collected'))}</th>
                <th>{sum('difference') === 0 ? '—' : <span className={sum('difference') < 0 ? 'bo-neg' : 'bo-warn'}>{sum('difference') > 0 ? '+' : '−'}{fcfa(Math.abs(sum('difference')))}</span>}</th>
                <th>{fcfa(sum('pending_amount'))}</th><th />
              </tr>
            </tfoot>
          </table>
        )}
      </section>
      <h2>{tb(l, 'cash_detail')}</h2>
      {data.length === 0 && <p className="muted">{tb(l, 'nothing_here')}</p>}
      {data.length > 0 && (
        <table className="bo-table">
          <thead><tr><th>{tb(l, 'reference')}</th><th>{tb(l, 'courier')}</th><th>{tb(l, 'date')}</th><th>{tb(l, 'expected')}</th><th>{tb(l, 'collected')}</th><th>{tb(l, 'difference')}</th><th>{tb(l, 'delivery_code')}</th><th /></tr></thead>
          <tbody>
            {data.map((d) => {
              const diff = (d.cash_collected ?? 0) - d.cash_to_collect;
              return (
                <tr key={d.id}>
                  <td className="mono">{d.order_reference}</td>
                  <td>{d.courier?.name ?? '—'}</td>
                  <td>{shortDate(d.delivered_at, l)}</td>
                  <td>{fcfa(d.cash_to_collect)}</td>
                  <td>{fcfa(d.cash_collected ?? 0)}</td>
                  <td>{diff === 0 ? '—' : <Badge tone={diff < 0 ? 'red' : 'yellow'}>{diff > 0 ? '+' : '−'}{fcfa(Math.abs(diff))}</Badge>}</td>
                  {/* preuve de remise : code donné par le client au livreur */}
                  <td>{d.code_confirmed === true ? <Badge tone="green">{tb(l, 'code_ok')}</Badge> : d.code_confirmed === false ? <Badge tone="red">{tb(l, 'code_wrong')}</Badge> : <Badge tone="yellow">{tb(l, 'code_none')}</Badge>}</td>
                  <td>
                    <form action={reconcileCash}>
                      <Back path={path} />
                      <input type="hidden" name="id" value={d.id} />
                      <button className="btn btn-primary btn-sm">{tb(l, 'reconcile')}</button>
                    </form>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      )}
    </Shell>
  );
}
