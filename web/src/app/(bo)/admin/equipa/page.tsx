import { api, locale, requireUser, tempPassword } from '@/lib/bo/api.ts';
import { tb, tf } from '@/lib/bo/i18n.ts';
import type { User } from '@/lib/bo/types.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { createAdmin, resetUserPassword, setAdminActive } from '../../actions.ts';

/** Admin : l'équipe. Le compte propriétaire crée, désactive ou réactive les autres admins. */
export default async function TeamPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash] = [await locale(), await searchParams];
  const [{ data: admins }, temp] = await Promise.all([api<{ data: User[] }>('GET', '/admin/team'), tempPassword()]);
  const path = '/admin/equipa';
  const owner = user.is_owner === true;
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tb(l, 'team_nav')} flash={flash}>
      {temp && flash.ok && <p className="bo-flash ok bo-temp-pw" role="status">{tf(l, 'temp_password_for', temp)}</p>}
      <p className="muted">{tb(l, 'team_page_text')}</p>
      <div className="bo-scroll">
        <table className="bo-table">
          <thead><tr><th>{tb(l, 'name')}</th><th>{tb(l, 'phone')}</th><th>E-mail</th><th /></tr></thead>
          <tbody>
            {admins.map((a) => {
              const manageable = owner && !a.is_owner && a.id !== user.id;
              return (
                <tr key={a.id}>
                  <td>
                    <strong>{a.name ?? a.phone}</strong>{' '}
                    {a.is_owner && <Badge tone="green">{tb(l, 'owner_badge')}</Badge>}{' '}
                    {a.id === user.id && <Badge tone="blue">{tb(l, 'you_badge')}</Badge>}{' '}
                    {a.is_active === false && <Badge tone="red">{tb(l, 'inactive_badge')}</Badge>}
                  </td>
                  <td><a className="small" href={`tel:${a.phone}`}>{a.phone}</a></td>
                  <td className="small">{a.email ?? '—'}</td>
                  <td className="bo-inline">
                    {manageable && (
                      <>
                        <form action={resetUserPassword}><Back path={path} /><input type="hidden" name="user_id" value={a.id} /><input type="hidden" name="who" value={a.name ?? a.phone} />
                          <button className="bo-chip">{tb(l, 'new_password')}</button></form>
                        <form action={setAdminActive}><Back path={path} /><input type="hidden" name="user_id" value={a.id} /><input type="hidden" name="active" value={a.is_active === false ? '1' : '0'} />
                          <button className="bo-chip">{tb(l, a.is_active === false ? 'reactivate' : 'deactivate')}</button></form>
                      </>
                    )}
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>
      {owner ? (
        <form action={createAdmin} className="bo-form bo-card narrow">
          <h2>{tb(l, 'new_admin')}</h2>
          <p className="small muted">{tb(l, 'new_admin_text')}</p>
          <Back path={path} />
          <label>{tb(l, 'name')}<input name="name" required minLength={2} maxLength={80} /></label>
          <label>{tb(l, 'phone')}<input name="phone" type="tel" inputMode="tel" required placeholder="955 12 34 56" /></label>
          <label>{tb(l, 'email_optional')}<input name="email" type="email" /></label>
          <button className="btn btn-primary">{tb(l, 'create')}</button>
        </form>
      ) : (
        <p className="small muted">{tb(l, 'owner_only_text')}</p>
      )}
    </Shell>
  );
}
