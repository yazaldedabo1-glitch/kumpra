import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb, tl } from '@/lib/bo/i18n.ts';
import type { Shop } from '@/lib/bo/types.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { ContractDossier, IdentityDossier } from '@/components/bo/IdentityDossier.tsx';
import { shopStatus, shortDate } from '@/components/bo/status.ts';
import { reviewShop } from '../../../actions.ts';

/** Fiche d'une boutique pour l'admin : dossier d'identité, contrat accepté et décision. */
export default async function AdminShopPage({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash, { id }] = [await locale(), await searchParams, await params];
  const { data: shop } = await api<{ data: Shop }>('GET', `/admin/shops/${Number(id)}`);
  const path = `/admin/lojas/${shop.id}`;
  const [label, tone] = shopStatus[shop.status];
  const canApprove = shop.status === 'suspended' || (!!shop.identity?.complete && !!shop.contract?.current);
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={shop.name} flash={flash}>
      <p><Link href={`/admin/lojas?status=${shop.status}`}>← {tb(l, 'shops')}</Link></p>
      <section className="bo-card">
        <p><Badge tone={tone}>{tb(l, label)}</Badge> <span className="small muted">{shortDate(shop.created_at, l)}</span></p>
        <p className="small">{shop.neighborhood} · {shop.phone}{shop.whatsapp ? ` · WhatsApp ${shop.whatsapp}` : ''}</p>
        {shop.description && <p className="small muted">{shop.description}</p>}
        {shop.status_reason && <p className="small">{tl(l, 'reason')} {shop.status_reason}</p>}
        <p><Link className="btn btn-outline btn-sm" href={`/admin/produtos?loja=${shop.id}`}>{tb(l, 'shop_products')}</Link></p>
      </section>
      <IdentityDossier l={l} shop={shop} />
      <ContractDossier l={l} shop={shop} />
      <form action={reviewShop} className="bo-inline bo-card">
        <Back path={path} />
        <input type="hidden" name="id" value={shop.id} />
        {shop.status !== 'verified' && (
          <button className="btn btn-primary btn-sm" name="action" value="approve" disabled={!canApprove} title={canApprove ? undefined : tb(l, shop.identity?.complete ? 'ct_none' : 'id_incomplete')}>{tb(l, 'approve')}</button>
        )}
        {(shop.status === 'pending' || shop.status === 'verified') && (
          <>
            <input name="reason" placeholder={tb(l, 'reason')} aria-label={tb(l, 'reason')} maxLength={255} />
            <button className="btn btn-outline btn-sm" name="action" value={shop.status === 'pending' ? 'reject' : 'suspend'}>{tb(l, shop.status === 'pending' ? 'reject' : 'suspend')}</button>
          </>
        )}
      </form>
    </Shell>
  );
}
