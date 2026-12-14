import { redirect } from 'next/navigation';

/** Ancienne page « Produtos da loja » : la liste est maintenant dans Produtos, filtrée par boutique. */
export default async function ShopProductsRedirect({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  redirect(`/admin/produtos?loja=${Number(id) || ''}`);
}
