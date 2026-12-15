import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { Page, Shop } from '@/lib/bo/types.ts';
import { Shell } from '@/components/bo/Shell.tsx';
import { ProductImport } from '@/components/bo/ProductImport.tsx';

const PATH = '/admin/produtos/importar';

/** Admin : import pour une boutique vérifiée (produits publiés directement). */
export default async function AdminImportPage({ searchParams }: { searchParams: Promise<{ loja?: string }> }) {
  const user = await requireUser(['admin']);
  const [l, sp] = [await locale(), await searchParams];
  const shops = (await api<Page<Shop>>('GET', '/admin/shops?per_page=200')).data
    .filter((s) => s.status === 'verified')
    .sort((a, b) => a.name.localeCompare(b.name));
  const shop = shops.find((s) => s.id === Number(sp.loja));

  return (
    <Shell user={user} locale={l} area="admin" path={PATH} title={shop ? `${tb(l, 'import_title')} · ${shop.name}` : tb(l, 'import_title')}>
      <p><Link href={shop ? `/admin/produtos?loja=${shop.id}` : '/admin/produtos'}>← {tb(l, 'products')}</Link></p>
      <form method="get" action={PATH} className="bo-findbar">
        <label>
          {tb(l, 'import_choose_shop')}{' '}
          <select name="loja" defaultValue={shop?.id ?? ''}>
            <option value="" />
            {shops.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
          </select>
        </label>{' '}
        <button className="btn btn-outline btn-sm" type="submit">OK</button>
      </form>
      {shop && <ProductImport key={shop.id} locale={l} shopId={shop.id} templateHref="/admin/produtos/importar/modelo" />}
    </Shell>
  );
}
