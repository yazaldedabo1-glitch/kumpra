import { api, locale } from '@/lib/bo/api.ts';
import { requireSeller } from '@/lib/bo/seller.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { Category } from '@/lib/bo/types.ts';
import { type Flash, Shell } from '@/components/bo/Shell.tsx';
import { ProductForm } from '@/components/bo/ProductForm.tsx';

export default async function NewProductPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const { user } = await requireSeller();
  const [l, flash] = [await locale(), await searchParams];
  const { data: categories } = await api<{ data: Category[] }>('GET', '/categories');
  const path = '/vendedor/produtos/novo';
  return (
    <Shell user={user} locale={l} area="seller" path={path} title={tb(l, 'new_product')} flash={flash}>
      <ProductForm locale={l} categories={categories} path={path} />
    </Shell>
  );
}
