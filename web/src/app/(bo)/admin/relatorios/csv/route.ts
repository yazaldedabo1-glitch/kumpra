// Export CSV d'un rapport admin : toutes les pages de l'API, au format Excel (pt/fr).
import { ApiError, api, locale } from '@/lib/bo/api.ts';
import { type Report, type ReportRow, type ReportType, filterQuery, reportTypes, toCsv } from '@/lib/bo/reports.ts';

const MAX_PAGES = 100; // 50 000 lignes au plus

export async function GET(request: Request) {
  const sp = Object.fromEntries(new URL(request.url).searchParams);
  const type: ReportType = reportTypes.includes(sp.tipo as ReportType) ? (sp.tipo as ReportType) : 'sales';
  const query = filterQuery(sp);
  const rows: ReportRow[] = [];
  try {
    for (let page = 1; page <= MAX_PAGES; page++) {
      const res = await api<Report>('GET', `/admin/reports/${type}?${query}&per_page=500&page=${page}`);
      rows.push(...res.data);
      if (page >= res.meta.last_page) break;
    }
  } catch (e) {
    if (e instanceof ApiError) return new Response(e.firstMessage, { status: e.status, headers: { 'Content-Type': 'text/plain; charset=utf-8' } });
    throw e;
  }
  const name = `kumpra-${type}-${sp.from || 'inicio'}-${sp.to || 'hoje'}.csv`.replace(/[^\w.-]/g, '');
  return new Response(toCsv(type, rows, await locale()), {
    headers: {
      'Content-Type': 'text/csv; charset=utf-8',
      'Content-Disposition': `attachment; filename="${name}"`,
      'Cache-Control': 'no-store',
    },
  });
}
