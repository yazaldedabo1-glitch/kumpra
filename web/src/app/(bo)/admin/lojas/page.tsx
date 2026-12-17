import Link from 'next/link';
import { api, locale, requireUser, tempPassword } from '@/lib/bo/api.ts';
import { tb, tf, tl } from '@/lib/bo/i18n.ts';
import type { Page, Shop, ShopStatus } from '@/lib/bo/types.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { IdentityBadge } from '@/components/bo/IdentityDossier.tsx';
import { shopStatus, shortDate } from '@/components/bo/status.ts';
import { createSeller, resetUserPassword, reviewShop } from '../../actions.ts';

const filters: (ShopStatus | '')[] = ['pending', 'verified', 'rejected', 'suspended', ''];

export default async function AdminShopsPage({ searchParams }: { searchParams: Promise<Flash & { status?: string }> }) {
  const user = await requireUser(['admin']);
  const [l, sp] = [await locale(), await searchParams];
  const status = (filters.includes(sp.status as ShopStatus) ? sp.status : 'pending') as ShopStatus | '';
  const [{ data }, temp] = await Promise.all([api<Page<Shop>>('GET', `/admin/shops${status ? `?status=${status}` : ''}`), tempPassword()]);
  const path = '/admin/lojas';
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tb(l, 'shops')} flash={sp}>
      <nav className="bo-tabs">
        {filters.map((f) => <Link key={f || 'all'} href={`${path}?status=${f}`} className={f === status ? 'active' : undefined}>{f ? tb(l, shopStatus[f][0]) : tb(l, 'all')}</Link>)}
      </nav>
      {temp && sp.ok && <p className="bo-flash ok bo-temp-pw" role="status">{tf(l, 'temp_password_for', temp)}</p>}
      {data.length === 0 && <p className="muted">{tb(l, 'nothing_here')}</p>}
      <div className="bo-list">
        {data.map((s) => {
          const [label, tone] = shopStatus[s.status];
          return (
            <article key={s.id} className="bo-card">
              <header className="row"><div><strong>{s.name}</strong> <Badge tone={tone}>{tb(l, label)}</Badge>{' '}
                <IdentityBadge l={l} shop={s} /></div><span className="small muted">{shortDate(s.created_at, l)}</span></header>
              <p className="small">{s.neighborhood} · {s.phone}{s.whatsapp ? ` · WhatsApp ${s.whatsapp}` : ''}{s.owner ? ` · ${tl(l, 'owner')} ${s.owner.name ?? s.owner.phone}` : ''}</p>
              {s.description && <p className="small muted">{s.description}</p>}
              {s.status_reason && <p className="small">{tl(l, 'reason')} {s.status_reason}</p>}
              <div className="bo-inline">
                <Link className="btn btn-primary btn-sm" href={`${path}/${s.id}`}>{tb(l, 'id_view')}</Link>
                <Link className="btn btn-outline btn-sm" href={`/admin/produtos?loja=${s.id}`}>{tb(l, 'shop_products')}</Link>
                {s.owner && (
                  <form action={resetUserPassword}><Back path={status ? `${path}?status=${status}` : path} /><input type="hidden" name="user_id" value={s.owner.id} />
                    <input type="hidden" name="who" value={s.owner.name ?? s.owner.phone} /><button className="bo-chip">{tb(l, 'new_password')}</button></form>
                )}
              </div>
              <form action={reviewShop} className="bo-inline">
                <Back path={status ? `${path}?status=${status}` : path} />
                <input type="hidden" name="id" value={s.id} />
                {s.status !== 'verified' && <button className="btn btn-primary btn-sm" name="action" value="approve">{tb(l, 'approve')}</button>}
                {(s.status === 'pending' || s.status === 'verified') && (
                  <>
                    <input name="reason" placeholder={tb(l, 'reason')} aria-label={tb(l, 'reason')} maxLength={255} />
                    <button className="btn btn-outline btn-sm" name="action" value={s.status === 'pending' ? 'reject' : 'suspend'}>{tb(l, s.status === 'pending' ? 'reject' : 'suspend')}</button>
                  </>
                )}
              </form>
            </article>
          );
        })}
      </div>
      <details className="bo-card bo-new-seller" open={sp.erro !== undefined && sp.erro !== ''}>
        <summary><strong>{tb(l, 'new_seller')}</strong></summary>
        <form action={createSeller} className="bo-form">
          <p className="small muted">{tb(l, 'new_seller_text')}</p>
          <Back path={path} />
          <input type="hidden" name="_done" value={`${path}?status=verified`} />
          <label>{tb(l, 'seller_name')}<input name="name" required minLength={2} maxLength={80} /></label>
          <label>{tb(l, 'phone')}<input name="phone" type="tel" inputMode="tel" required placeholder="955 12 34 56" /></label>
          <label>{tb(l, 'email_optional')}<input name="email" type="email" /></label>
          <label>{tb(l, 'shop_name')}<input name="shop_name" required minLength={2} maxLength={120} /></label>
          <label>{tb(l, 'neighborhood')}<input name="neighborhood" required maxLength={120} /></label>
          <label>{tb(l, 'whatsapp')}<input name="whatsapp" type="tel" inputMode="tel" /></label>
          <label>{tb(l, 'description')}<textarea name="description" rows={3} maxLength={2000} /></label>
          <button className="btn btn-primary">{tb(l, 'create')}</button>
        </form>
      </details>
    </Shell>
  );
}
