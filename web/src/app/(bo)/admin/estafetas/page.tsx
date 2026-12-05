import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { Courier } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { createCourier } from '../../actions.ts';

export default async function CouriersPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash] = [await locale(), await searchParams];
  const couriers = await api<Courier[]>('GET', '/admin/couriers');
  const path = '/admin/estafetas';
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tb(l, 'couriers')} flash={flash}>
      <table className="bo-table">
        <thead><tr><th>{tb(l, 'name')}</th><th>{tb(l, 'phone')}</th><th>{tb(l, 'active_deliveries')}</th><th>{tb(l, 'cash_in_hand')}</th></tr></thead>
        <tbody>
          {couriers.map((c) => (
            <tr key={c.id}><td>{c.name}</td><td>{c.phone}</td><td>{c.active_deliveries}</td><td>{fcfa(c.cash_in_hand)}</td></tr>
          ))}
        </tbody>
      </table>
      <form action={createCourier} className="bo-form bo-card narrow">
        <h2>{tb(l, 'new_courier')}</h2>
        <Back path={path} />
        <label>{tb(l, 'name')}<input name="name" required /></label>
        <label>{tb(l, 'phone')}<input name="phone" type="tel" inputMode="tel" required /></label>
        <button className="btn btn-primary">{tb(l, 'add')}</button>
      </form>
    </Shell>
  );
}
