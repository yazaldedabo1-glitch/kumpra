import Link from 'next/link';
import { locale } from '@/lib/bo/api.ts';
import { requireSeller } from '@/lib/bo/seller.ts';
import { tb } from '@/lib/bo/i18n.ts';
import { Shell } from '@/components/bo/Shell.tsx';
import { ProductImport } from '@/components/bo/ProductImport.tsx';

export default async function SellerImportPage() {
  const { user } = await requireSeller();
  const l = await locale();
  return (
    <Shell user={user} locale={l} area="seller" path="/vendedor/produtos/importar" title={tb(l, 'import_title')}>
      <p><Link href="/vendedor/produtos">← {tb(l, 'products')}</Link></p>
      <ProductImport locale={l} templateHref="/vendedor/produtos/importar/modelo" />
    </Shell>
  );
}
