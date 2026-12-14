import Link from 'next/link';
import { api, locale, requireUser, tempPassword } from '@/lib/bo/api.ts';
import { tb, tf } from '@/lib/bo/i18n.ts';
import type { Courier } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { shortDate } from '@/components/bo/status.ts';
import { createCourier, resetUserPassword } from '../../actions.ts';

/** Admin : livreurs, les plus chargés d'abord, avec leurs zones du moment et le cash qu'ils portent. */
export default async function CouriersPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash] = [await locale(), await searchParams];
  const [couriers, temp] = await Promise.all([api<Courier[]>('GET', '/admin/couriers'), tempPassword()]);
  const path = '/admin/estafetas';
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tb(l, 'couriers')} flash={flash}>
      {temp && flash.ok && <p className="bo-flash ok bo-temp-pw" role="status">{tf(l, 'temp_password_for', temp)}</p>}
      <div className="bo-scroll">
        <table className="bo-table">
          <thead><tr>
            <th>{tb(l, 'name')}</th><th>{tb(l, 'active_deliveries')}</th><th>{tb(l, 'zones')}</th><th>{tb(l, 'to_collect')}</th>
            <th>{tb(l, 'delivered_today')}</th><th>{tb(l, 'cash_in_hand')}</th><th>{tb(l, 'last_activity')}</th><th />
          </tr></thead>
          <tbody>
            {couriers.map((c) => (
              <tr key={c.id}>
                <td><strong>{c.name ?? c.phone}</strong><br /><a className="small" href={`tel:${c.phone}`}>{c.phone}</a></td>
                <td className="num">{c.active_deliveries}</td>
                <td>{c.zones?.length ? c.zones.join(', ') : '—'}</td>
                <td className="num">{c.to_collect ? fcfa(c.to_collect) : '—'}</td>
                <td className="num">{c.delivered_today ?? 0}</td>
                <td className="num">{fcfa(c.cash_in_hand)}</td>
                <td className="small">{shortDate(c.last_activity_at, l)}</td>
                <td className="bo-inline">
                  <Link href={`${path}/${c.id}`}>{tb(l, 'details')}</Link>
                  <form action={resetUserPassword}><Back path={path} /><input type="hidden" name="user_id" value={c.id} /><input type="hidden" name="who" value={c.name ?? c.phone} />
                    <button className="bo-chip">{tb(l, 'new_password')}</button></form>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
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
