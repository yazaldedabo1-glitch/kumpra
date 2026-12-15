'use server';
// Import de produits par tableur : renvoie l'aperçu, les erreurs ligne par ligne ou le résultat,
// affichés par le composant ProductImport (pas de redirection : le fichier reste choisi pour corriger).
import { revalidatePath } from 'next/cache';
import { apiRaw, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';

export type ImportPreview = { line: number; name: string; variants: number; price_from: number; stock: number; photos: number };
export type ImportState = {
  status: 'idle' | 'preview' | 'errors' | 'done' | 'failed';
  message?: string;
  products?: number;
  variants?: number;
  photos?: number;
  created?: number;
  errors?: { line: number; message: string }[];
  warnings?: string[];
  preview?: ImportPreview[];
};

export async function importProducts(_prev: ImportState, f: FormData): Promise<ImportState> {
  const shopId = Number(f.get('shop_id')) || 0;
  const user = await requireUser(shopId ? ['admin'] : ['seller', 'admin']);
  const file = f.get('file');
  if (!(file instanceof File) || file.size === 0) return { status: 'failed', message: tb(await locale(), 'import_file') + ' ?' };

  const body = new FormData();
  body.append('file', file, file.name || 'produtos.csv');
  const dryRun = f.get('mode') !== 'import';
  if (dryRun) body.append('dry_run', '1');
  if (f.get('draft')) body.append('draft', '1');

  const path = shopId && user.role === 'admin' ? `/admin/shops/${shopId}/products/import` : '/seller/products/import';
  const res = await apiRaw<ImportState & { message?: string; errors?: unknown }>('POST', path, body);
  if (!res) return { status: 'failed', message: tb(await locale(), 'import_demo') };

  const json = res.json;
  if (res.status === 422) {
    // erreurs du fichier (liste de lignes) ou de validation Laravel (objet champ → messages)
    const errors = Array.isArray(json.errors)
      ? (json.errors as ImportState['errors'])
      : Object.values((json.errors ?? {}) as Record<string, string[]>).flat().map((message) => ({ line: 0, message }));
    return { ...json, status: 'errors', errors };
  }
  if (res.status >= 400) return { status: 'failed', message: json.message ?? `HTTP ${res.status}` };
  if (!dryRun) {
    revalidatePath(shopId ? '/admin/produtos' : '/vendedor/produtos');
    return { ...json, status: 'done' };
  }
  return { ...json, status: 'preview' };
}
