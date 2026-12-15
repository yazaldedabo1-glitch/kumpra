import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { CashDelivery, Page } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { shortDate } from '@/components/bo/status.ts';
import { reconcileCash } from '../../actions.ts';

export default async function CashPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash] = [await locale(), await searchParams];
  const { data } = await api<Page<CashDelivery>>('GET', '/admin/deliveries/pending-cash');
  const path = '/admin/caixa';
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tb(l, 'cash')} flash={flash}>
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
