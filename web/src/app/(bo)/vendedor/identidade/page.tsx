import Link from 'next/link';
import { redirect } from 'next/navigation';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { ShopIdentity } from '@/lib/bo/types.ts';
import { type Flash, Shell } from '@/components/bo/Shell.tsx';
import { IdentityForm } from '@/components/bo/IdentityForm.tsx';
import { getMyShop } from '@/lib/bo/seller.ts';

/** Vérification d'identité du vendeur : pièce d'identité et selfie vidéo, avant la validation de la boutique. */
export default async function IdentityPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser();
  const [l, flash, shop] = [await locale(), await searchParams, await getMyShop()];
  if (!shop) redirect('/vendedor');
  const path = '/vendedor/identidade';
  const { data: identity } = await api<{ data: ShopIdentity }>('GET', '/seller/shop/identity');
  const locked = shop.status === 'verified' || shop.status === 'suspended';
  return (
    <Shell user={user} locale={l} area="seller" path={path} title={tb(l, 'id_title')} flash={flash}>
      {locked ? (
        <p className="bo-flash ok">✓ {tb(l, 'id_locked')}</p>
      ) : (
        <>
          <p className="muted">{tb(l, 'id_intro')}</p>
          {identity.complete && <p className="bo-flash ok">✓ {tb(l, 'id_done')}</p>}
          {identity.complete && !shop.contract?.current && <p className="bo-flash info bo-id-todo">{tb(l, 'ct_todo')} <Link className="btn btn-primary btn-sm" href="/vendedor/contrato">{tb(l, 'ct_start')}</Link></p>}
          <IdentityForm locale={l} identity={identity} back={path} />
        </>
      )}
    </Shell>
  );
}
