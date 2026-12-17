import Link from 'next/link';
import { api, locale, requireUser, tempPassword } from '@/lib/bo/api.ts';
import { tb, tf, tl } from '@/lib/bo/i18n.ts';
import type { Page, Shop, ShopStatus } from '@/lib/bo/types.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { ContractBadge, IdentityBadge } from '@/components/bo/IdentityDossier.tsx';
import { shopStatus, shortDate } from '@/components/bo/status.ts';
import { createSeller, resetUserPassword } from '../../actions.ts';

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
          const here = status ? `${path}?status=${status}` : path;
          return (
            <article key={s.id} className="bo-card bo-shop">
              <Link className="bo-shop-main" href={`${path}/${s.id}`}>
                <strong>{s.name}</strong>
                <span className="small muted">
                  {[s.neighborhood, s.owner?.name, s.phone].filter(Boolean).join(' · ')} · {shortDate(s.created_at, l)}
                </span>
              </Link>
              <div className="bo-shop-tags">
                <Badge tone={tone}>{tb(l, label)}</Badge>
                {/* boutiques validées avant les dossiers : pas de badge « Sem dossier » inutile */}
                {(s.status !== 'verified' || s.identity?.complete) && <IdentityBadge l={l} shop={s} />}
                {(s.status !== 'verified' || s.contract) && <> <ContractBadge l={l} shop={s} /></>}
              </div>
              <div className="bo-shop-actions">
                <Link className={`btn btn-sm ${s.status === 'pending' ? 'btn-primary' : 'btn-outline'}`} href={`${path}/${s.id}`}>
                  {tb(l, s.status === 'pending' ? 'id_view' : 'open')}
                </Link>
                <details className="bo-more">
                  <summary aria-label={tb(l, 'more_actions')}>⋯</summary>
                  <div className="bo-more-menu">
                    <Link href={`/admin/produtos?loja=${s.id}`}>{tb(l, 'shop_products')}</Link>
                    {s.owner && (
                      <form action={resetUserPassword}><Back path={here} /><input type="hidden" name="user_id" value={s.owner.id} />
                        <input type="hidden" name="who" value={s.owner.name ?? s.owner.phone} /><button>{tb(l, 'new_password')}</button></form>
                    )}
                  </div>
                </details>
              </div>
              {s.status_reason && <p className="small bo-shop-reason">{tl(l, 'reason')} {s.status_reason}</p>}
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
