import { redirect } from 'next/navigation';
import { locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { shopStatus } from '@/components/bo/status.ts';
import { saveShop } from '../../actions.ts';
import { getMyShop } from '@/lib/bo/seller.ts';

export default async function ShopPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser();
  const [l, flash, shop] = [await locale(), await searchParams, await getMyShop()];
  if (!shop) redirect('/vendedor');
  const path = '/vendedor/loja';
  const [label, tone] = shopStatus[shop.status];
  return (
    <Shell user={user} locale={l} area="seller" path={path} title={tb(l, 'shop')} flash={flash}>
      <p><Badge tone={tone}>{tb(l, label)}</Badge></p>
      <form action={saveShop} className="bo-form bo-card narrow">
        <Back path={path} />
        <input type="hidden" name="_method" value="PATCH" />
        <label>{tb(l, 'shop_name')}<input name="name" defaultValue={shop.name} required /></label>
        <label>{tb(l, 'neighborhood')}<input name="neighborhood" defaultValue={shop.neighborhood ?? ''} required /></label>
        <label>{tb(l, 'whatsapp')}<input name="whatsapp" defaultValue={shop.whatsapp ?? ''} type="tel" /></label>
        <label>{tb(l, 'description')}<textarea name="description" rows={4} defaultValue={shop.description ?? ''} /></label>
        <button className="btn btn-primary">{tb(l, 'save')}</button>
      </form>
    </Shell>
  );
}
