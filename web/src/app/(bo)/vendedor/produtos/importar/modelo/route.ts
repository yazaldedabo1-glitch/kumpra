import { apiFile } from '@/lib/bo/api.ts';
import { csvDownload } from '@/lib/bo/csv-download.ts';

/** Modèle de tableur, téléchargé à travers le site (le jeton reste côté serveur). */
export async function GET() {
  return csvDownload(await apiFile('/seller/products/import/template'));
}
