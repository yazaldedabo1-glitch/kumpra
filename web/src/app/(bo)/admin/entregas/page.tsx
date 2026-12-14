import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb, tf } from '@/lib/bo/i18n.ts';
import type { DeliveryZone } from '@/lib/bo/types.ts';
import { durationRange } from '@/lib/format.ts';
import { Back, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { deleteZone, saveZone } from '../../actions.ts';

const PATH = '/admin/entregas';

/** Admin : délai de livraison annoncé aux clients, quartier par quartier. */
export default async function DeliveryZonesPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash] = [await locale(), await searchParams];
  const { data: zones, default: fallback } = await api<{ data: DeliveryZone[]; default: { min: number; max: number } }>('GET', '/admin/delivery-zones');
  const num = (name: string, value: number, form: string, label: string, min = 10, max = 2880) => (
    <input form={form} name={name} type="number" inputMode="numeric" min={min} max={max} step={5} defaultValue={value} required aria-label={label} />
  );
  return (
    <Shell user={user} locale={l} area="admin" path={PATH} title={tb(l, 'zones_nav')} flash={flash}>
      <p className="muted">{tb(l, 'zones_intro')}</p>
      <div className="bo-scroll">
        <table className="bo-table bo-zones">
          <thead><tr>
            <th>{tb(l, 'neighborhood')}</th><th>{tb(l, 'zone_min')}</th><th>{tb(l, 'zone_max')}</th><th>{tb(l, 'zone_ride')}</th>
            <th>{tb(l, 'zone_shown')}</th><th>{tb(l, 'zone_active')}</th><th />
          </tr></thead>
          <tbody>
            {zones.map((z) => {
              const form = `zone-${z.id}`;
              return (
                <tr key={z.id} className={z.is_active ? undefined : 'muted'}>
                  <td><strong>{z.neighborhood}</strong></td>
                  <td>{num('min_minutes', z.min_minutes, form, `${z.neighborhood} · ${tb(l, 'zone_min')}`)}</td>
                  <td>{num('max_minutes', z.max_minutes, form, `${z.neighborhood} · ${tb(l, 'zone_max')}`)}</td>
                  <td>{num('ride_minutes', z.ride_minutes, form, `${z.neighborhood} · ${tb(l, 'zone_ride')}`, 5, 240)}</td>
                  <td className="nowrap">{durationRange(z.min_minutes, z.max_minutes)}</td>
                  <td><input form={form} type="checkbox" name="is_active" value="1" defaultChecked={z.is_active} aria-label={`${z.neighborhood} · ${tb(l, 'zone_active')}`} /></td>
                  <td>
                    <div className="bo-inline">
                      <form id={form} action={saveZone}><Back path={PATH} /><input type="hidden" name="id" value={z.id} />
                        <button className="btn btn-primary btn-sm">{tb(l, 'save')}</button></form>
                      <form action={deleteZone}><Back path={PATH} /><input type="hidden" name="id" value={z.id} />
                        <button className="btn btn-outline btn-sm">{tb(l, 'zone_delete')}</button></form>
                    </div>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
      <p className="small muted">{tf(l, 'zone_default', { range: durationRange(fallback.min, fallback.max) })}</p>
      <form action={saveZone} className="bo-form bo-card narrow">
        <h2>{tb(l, 'zone_new')}</h2>
        <Back path={PATH} />
        <label>{tb(l, 'neighborhood')}<input name="neighborhood" required minLength={2} maxLength={120} /></label>
        <label>{tb(l, 'zone_min')}<input name="min_minutes" type="number" min={10} max={2880} step={5} defaultValue={60} required /></label>
        <label>{tb(l, 'zone_max')}<input name="max_minutes" type="number" min={10} max={2880} step={5} defaultValue={180} required /></label>
        <label>{tb(l, 'zone_ride')}<input name="ride_minutes" type="number" min={5} max={240} step={5} defaultValue={30} required /></label>
        <button className="btn btn-primary">{tb(l, 'add')}</button>
      </form>
    </Shell>
  );
}
