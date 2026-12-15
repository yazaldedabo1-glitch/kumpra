import { apiFile } from '@/lib/bo/api.ts';
import { csvDownload } from '@/lib/bo/csv-download.ts';

export async function GET() {
  return csvDownload(await apiFile('/admin/products-import/template'));
}
