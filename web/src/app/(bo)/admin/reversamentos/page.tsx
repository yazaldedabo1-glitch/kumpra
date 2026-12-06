import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { Page, Payout, PayoutBalance } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { dayDate, shortDate } from '@/components/bo/status.ts';
import { cancelPayout, createPayout, payPayout } from '../../actions.ts';

/** Reversements aux vendeurs : ce que Kumpra doit à chaque boutique, puis le paiement (espèces ou Orange Money). */
export default async function PayoutsPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash] = [await locale(), await searchParams];
  const [balances, pending, paid] = await Promise.all([
    api<{ data: PayoutBalance[] }>('GET', '/admin/payouts/balances'),
    api<Page<Payout>>('GET', '/admin/payouts?status=pending'),
    api<Page<Payout>>('GET', '/admin/payouts?status=paid'),
  ]);
  const path = '/admin/reversamentos';
  const period = (p: Payout) => `${dayDate(p.period_start, l)} – ${dayDate(p.period_end, l)}`;

  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tb(l, 'payouts')} flash={flash}>
      <section className="bo-card">
        <h2>{tb(l, 'payouts_due')}</h2>
        <p className="small muted">{tb(l, 'payouts_due_note')}</p>
        {balances.data.length === 0 ? <p className="muted">{tb(l, 'nothing_here')}</p> : (
          <table className="bo-table">
            <thead><tr><th>{tb(l, 'payout_shop')}</th><th>{tb(l, 'payout_items')}</th><th>{tb(l, 'payout_gross')}</th><th>{tb(l, 'commission')}</th><th>{tb(l, 'net')}</th><th>{tb(l, 'payout_awaiting')}</th><th /></tr></thead>
            <tbody>
              {balances.data.map((b) => (
                <tr key={b.shop.id}>
                  <td><strong>{b.shop.name}</strong><br /><span className="small muted">{b.shop.phone}</span></td>
                  <td>{b.items}</td>
                  <td>{fcfa(b.gross)}</td>
                  <td>{fcfa(b.commission)}</td>
                  <td><strong>{fcfa(b.net)}</strong></td>
                  <td className="muted">{b.awaiting_cash ? fcfa(b.awaiting_cash) : '—'}</td>
                  <td>
                    {b.net > 0 && (
                      <form action={createPayout}>
                        <Back path={path} />
                        <input type="hidden" name="shop_id" value={b.shop.id} />
                        <button className="btn btn-primary btn-sm">{tb(l, 'payout_prepare')}</button>
                      </form>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </section>

      <section className="bo-card">
        <h2>{tb(l, 'payouts_pending')}</h2>
        {pending.data.length === 0 && <p className="muted">{tb(l, 'nothing_here')}</p>}
        <div className="bo-list">
          {pending.data.map((p) => (
            <article key={p.id} className="bo-card">
              <header className="row">
                <span><strong>{p.shop?.name}</strong> · {fcfa(p.net_amount)}</span>
                <span className="small muted">{period(p)} · {p.items_count} {tb(l, 'payout_items').toLowerCase()}</span>
              </header>
              <p className="small muted">{tb(l, 'payout_gross')} {fcfa(p.gross_amount)} − {tb(l, 'commission')} {fcfa(p.commission_amount)}</p>
              <form action={payPayout} className="bo-inline">
                <Back path={path} />
                <input type="hidden" name="id" value={p.id} />
                <select name="method" aria-label={tb(l, 'payout_method')} defaultValue="cash">
                  <option value="cash">{tb(l, 'payout_cash')}</option>
                  <option value="orange_money">Orange Money</option>
                </select>
                <input name="reference" placeholder={tb(l, 'payout_reference')} aria-label={tb(l, 'payout_reference')} maxLength={100} />
                <button className="btn btn-primary btn-sm">{tb(l, 'payout_mark_paid')}</button>
              </form>
              <form action={cancelPayout}>
                <Back path={path} />
                <input type="hidden" name="id" value={p.id} />
                <button className="bo-link danger small">{tb(l, 'payout_cancel')}</button>
              </form>
            </article>
          ))}
        </div>
      </section>

      <section className="bo-card">
        <h2>{tb(l, 'payouts_paid')}</h2>
        {paid.data.length === 0 ? <p className="muted">{tb(l, 'nothing_here')}</p> : (
          <table className="bo-table">
            <thead><tr><th>{tb(l, 'payout_shop')}</th><th>{tb(l, 'payout_period')}</th><th>{tb(l, 'net')}</th><th>{tb(l, 'payout_method')}</th><th>{tb(l, 'date')}</th></tr></thead>
            <tbody>
              {paid.data.map((p) => (
                <tr key={p.id}>
                  <td>{p.shop?.name}</td>
                  <td>{period(p)}</td>
                  <td><strong>{fcfa(p.net_amount)}</strong></td>
                  <td>{p.method === 'orange_money' ? `Orange Money ${p.reference ?? ''}` : tb(l, 'payout_cash')}</td>
                  <td>{shortDate(p.paid_at, l)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </section>
    </Shell>
  );
}
