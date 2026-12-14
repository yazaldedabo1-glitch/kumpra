import { api, locale } from '@/lib/bo/api.ts';
import { requireSeller } from '@/lib/bo/seller.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { Page, SellerOrder, SellerPayouts } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Badge, type Flash, Shell, Stat } from '@/components/bo/Shell.tsx';
import { orderStatus, shortDate } from '@/components/bo/status.ts';

export default async function RevenuePage({ searchParams }: { searchParams: Promise<Flash> }) {
  const { user } = await requireSeller();
  const [l, flash] = [await locale(), await searchParams];
  const [{ data }, { data: pay }] = await Promise.all([
    api<Page<SellerOrder>>('GET', '/seller/orders'),
    api<{ data: SellerPayouts }>('GET', '/seller/payouts'),
  ]);
  const live = data.filter((o) => !['cancelled', 'returned'].includes(o.status));
  const delivered = live.filter((o) => o.status === 'delivered');
  const sum = (list: SellerOrder[], k: 'net' | 'commission' | 'shop_total') => list.reduce((s, o) => s + o[k], 0);
  return (
    <Shell user={user} locale={l} area="seller" path="/vendedor/receitas" title={tb(l, 'revenue')} flash={flash}>
      <div className="bo-stats">
        <Stat label={tb(l, 'seller_balance')} value={fcfa(pay.balance.net + pay.balance.pending_payouts)} />
        <Stat label={tb(l, 'seller_awaiting')} value={fcfa(pay.balance.awaiting_cash)} />
        <Stat label={tb(l, 'earned')} value={fcfa(sum(delivered, 'net'))} />
        <Stat label={tb(l, 'upcoming')} value={fcfa(sum(live, 'net') - sum(delivered, 'net'))} />
        <Stat label={tb(l, 'commission')} value={fcfa(sum(delivered, 'commission'))} />
      </div>
      <p className="small muted">{tb(l, 'commission_note')} {tb(l, 'payouts_note')}</p>
      {pay.payouts.length > 0 && (
        <section className="bo-card">
          <h2>{tb(l, 'seller_payouts')}</h2>
          <table className="bo-table">
            <thead><tr><th>{tb(l, 'date')}</th><th>{tb(l, 'net')}</th><th>{tb(l, 'payout_method')}</th><th /></tr></thead>
            <tbody>
              {pay.payouts.map((p) => (
                <tr key={p.id}>
                  <td>{shortDate(p.paid_at ?? p.created_at, l)}</td>
                  <td><strong>{fcfa(p.net_amount)}</strong></td>
                  <td>{p.method === 'orange_money' ? 'Orange Money' : p.method === 'cash' ? tb(l, 'payout_cash') : '—'}</td>
                  <td><Badge tone={p.status === 'paid' ? 'green' : 'yellow'}>{tb(l, p.status === 'paid' ? 'payout_status_paid' : 'payout_status_pending')}</Badge></td>
                </tr>
              ))}
            </tbody>
          </table>
        </section>
      )}
      <table className="bo-table">
        <thead><tr><th>{tb(l, 'reference')}</th><th>{tb(l, 'date')}</th><th>{tb(l, 'total')}</th><th>{tb(l, 'commission')}</th><th>{tb(l, 'net')}</th></tr></thead>
        <tbody>
          {live.map((o) => {
            const [label, tone] = orderStatus[o.status];
            return (
              <tr key={o.reference}>
                <td><span className="mono">{o.reference}</span> <Badge tone={tone}>{tb(l, label)}</Badge></td>
                <td>{shortDate(o.created_at, l)}</td>
                <td>{fcfa(o.shop_total)}</td>
                <td>{fcfa(o.commission)}</td>
                <td><strong>{fcfa(o.net)}</strong></td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </Shell>
  );
}
