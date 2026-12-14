// Rapports financiers de l'admin : colonnes, libellés (pt, kriol, fr) et export CSV.
// Partagé par la page /admin/relatorios et l'export /admin/relatorios/csv.
import type { Locale } from '../i18n.ts';

export type ReportType = 'sales' | 'deliveries' | 'payouts';
export const reportTypes: ReportType[] = ['sales', 'deliveries', 'payouts'];
export type ReportRow = Record<string, string | number | null>;
export interface Report { type: ReportType; summary: Record<string, number>; data: ReportRow[]; meta: { current_page: number; last_page: number; total: number } }

type Entry = Record<Locale, string>;
const d = (pt: string, kea: string, fr: string): Entry => ({ pt, kea, fr });

const labels = {
  // onglets
  sales: d('Vendas', 'Bendas', 'Ventes'),
  deliveries: d('Caixa dos estafetas', 'Kaxa di stafetas', 'Caisse des livreurs'),
  payouts: d('Pagamentos às lojas', 'Pagamentus pa lojas', 'Reversements aux boutiques'),
  // colonnes
  date: d('Data', 'Data', 'Date'),
  reference: d('Encomenda', 'Pididu', 'Commande'),
  shop: d('Loja', 'Loja', 'Boutique'),
  product: d('Produto', 'Produtu', 'Produit'),
  quantity: d('Qtd.', 'Kant.', 'Qté'),
  unit_price: d('Preço unitário', 'Presu di un', 'Prix unitaire'),
  line_total: d('Total', 'Total', 'Total'),
  commission: d('Comissão', 'Komison', 'Commission'),
  seller_net: d('Líquido loja', 'Likidu loja', 'Net boutique'),
  status: d('Estado', 'Estadu', 'Statut'),
  payment_method: d('Pagamento', 'Pagamentu', 'Paiement'),
  payment_status: d('Estado do pagamento', 'Estadu di pagamentu', 'État du paiement'),
  courier: d('Estafeta', 'Stafeta', 'Livreur'),
  order_total: d('Total encomenda', 'Total di pididu', 'Total commande'),
  cash_to_collect: d('A receber', 'Pa risibi', 'À encaisser'),
  cash_collected: d('Recebido', 'Risibidu', 'Encaissé'),
  difference: d('Diferença', 'Diferensa', 'Écart'),
  delivered_at: d('Entregue em', 'Intregadu na', 'Livré le'),
  reconciled_at: d('Numerário entregue em', 'Dinheru intregadu na', 'Espèces remises le'),
  period_start: d('Período de', 'Periodu di', 'Période du'),
  period_end: d('até', 'ti', 'au'),
  gross: d('Vendas brutas', 'Bendas brutu', 'Ventes brutes'),
  net: d('A pagar à loja', 'Pa paga loja', 'Net à reverser'),
  method: d('Meio', 'Meiu', 'Moyen'),
  paid_at: d('Pago em', 'Pagadu na', 'Payé le'),
  // totaux
  orders: d('Encomendas', 'Pididus', 'Commandes'),
  payouts_count: d('Pagamentos', 'Pagamentus', 'Reversements'),
  deliveries_count: d('Entregas', 'Intregas', 'Livraisons'),
  payment_reference: d('Referência', 'Referensia', 'Référence'),
  items: d('Artigos', 'Artigus', 'Articles'),
  delivery_fees: d('Taxas de entrega', 'Taksa di intrega', 'Frais de livraison'),
  kumpra_revenue: d('Receita Kumpra', 'Ganhu di Kumpra', 'Revenu Kumpra'),
  to_collect: d('A receber', 'Pa risibi', 'À encaisser'),
  collected: d('Recebido', 'Risibidu', 'Encaissé'),
  reconciled: d('Entregue ao escritório', 'Intregadu na skritoriu', 'Remis au bureau'),
  not_reconciled: d('Ainda com os estafetas', 'Inda ku stafetas', 'Encore chez les livreurs'),
  paid: d('Pago', 'Pagadu', 'Payé'),
  to_pay: d('Por pagar', 'Pa paga', 'Reste à payer'),
  // page
  title: d('Relatórios', 'Relatoriu', 'Rapports'),
  from: d('De', 'Di', 'Du'),
  to: d('Até', 'Ti', 'Au'),
  all: d('Todos', 'Tudu', 'Tous'),
  all_shops: d('Todas as lojas', 'Tudu lojas', 'Toutes les boutiques'),
  all_couriers: d('Todos os estafetas', 'Tudu stafetas', 'Tous les livreurs'),
  not_cancelled: d('Todos menos cancelados', 'Tudu menus kanseladu', 'Tous sauf annulés'),
  filter: d('Aplicar', 'Aplika', 'Appliquer'),
  filters: d('Filtros', 'Filtrus', 'Filtres'),
  clear: d('Limpar', 'Limpa', 'Effacer'),
  any_date: d('Sempre', 'Sempri', 'Tout'),
  p_today: d('Hoje', 'Aos', 'Aujourd’hui'),
  p_7: d('7 dias', '7 dia', '7 jours'),
  p_30: d('30 dias', '30 dia', '30 jours'),
  p_month: d('Este mês', 'Es mis', 'Ce mois'),
  p_last_month: d('Mês passado', 'Mis pasadu', 'Mois dernier'),
  other_dates: d('Outras datas', 'Otus datas', 'Autres dates'),
  csv: d('CSV', 'CSV', 'CSV'),
  pdf: d('PDF', 'PDF', 'PDF'),
  lines: d('linhas', 'linhas', 'lignes'),
  previous: d('Anterior', 'Antis', 'Précédent'),
  next: d('Seguinte', 'Dipus', 'Suivant'),
  none: d('Nada neste período.', 'Nada na es periodu.', 'Rien sur cette période.'),
  cash_on_delivery: d('Na entrega', 'Na intrega', 'À la livraison'),
  orange_money: d('Orange Money', 'Orange Money', 'Orange Money'),
  cash: d('Numerário', 'Dinheru', 'Espèces'),
} satisfies Record<string, Entry>;

/** Statuts (articles, livraisons, paiements, reversements) tels que l'API les renvoie. */
const statusLabels: Record<string, Entry> = {
  pending: d('Pendente', 'Na spera', 'En attente'),
  confirmed: d('Confirmado', 'Konfirmadu', 'Confirmé'),
  ready: d('Pronto', 'Prontu', 'Prêt'),
  delivered: d('Entregue', 'Intregadu', 'Livré'),
  cancelled: d('Cancelado', 'Kanseladu', 'Annulé'),
  assigned: d('Atribuído', 'Da stafeta', 'Attribué'),
  picked_up: d('Recolhido', 'Panhadu', 'Récupéré'),
  failed: d('Falhou', 'Falha', 'Échec'),
  paid: d('Pago', 'Pagadu', 'Payé'),
  refunded: d('Reembolsado', 'Dinheru torna', 'Remboursé'),
};
const statusColumns = new Set(['status', 'payment_status']);
/** Libellé d'un statut, pour les tableaux, les exports et la liste des filtres. */
export const statusText = (locale: string, value: string): string => statusLabels[value]?.[locale as Locale] ?? statusLabels[value]?.pt ?? value;

export type ReportKey = keyof typeof labels;
export const tr = (locale: string, key: ReportKey): string => labels[key][locale as Locale] ?? labels[key].pt;

/** Colonnes de chaque rapport, dans l'ordre d'affichage et d'export. */
export const columns: Record<ReportType, ReportKey[]> = {
  sales: ['date', 'reference', 'shop', 'product', 'quantity', 'unit_price', 'line_total', 'commission', 'seller_net', 'status', 'payment_method', 'payment_status', 'courier'],
  deliveries: ['date', 'reference', 'courier', 'status', 'payment_method', 'order_total', 'cash_to_collect', 'cash_collected', 'difference', 'delivered_at', 'reconciled_at'],
  payouts: ['date', 'shop', 'period_start', 'period_end', 'gross', 'commission', 'net', 'status', 'method', 'payment_reference', 'paid_at'],
};
/** Libellé d'un total (les compteurs ne reprennent pas le nom de l'onglet). */
export const totalLabel = (key: string): ReportKey => (key === 'deliveries' ? 'deliveries_count' : key === 'payouts' ? 'payouts_count' : key) as ReportKey;
/** Totaux affichés en haut, dans l'ordre. */
export const totals: Record<ReportType, string[]> = {
  sales: ['gross', 'commission', 'delivery_fees', 'kumpra_revenue', 'seller_net', 'orders', 'items'],
  deliveries: ['to_collect', 'collected', 'reconciled', 'not_reconciled', 'deliveries'],
  payouts: ['net', 'paid', 'to_pay', 'gross', 'commission', 'payouts'],
};
const counts = new Set<string>(['orders', 'items', 'deliveries', 'payouts', 'quantity']);
export const isMoney = (key: string) => !counts.has(key);
/** Valeurs codées traduites : statuts et méthodes de paiement. */
export const cellText = (locale: string, value: string | number | null, column = ''): string => {
  if (value === null) return '';
  if (typeof value === 'string' && statusColumns.has(column)) return statusText(locale, value);
  if (typeof value === 'string' && ['cash_on_delivery', 'orange_money', 'cash'].includes(value)) return tr(locale, value as ReportKey);
  return String(value);
};

/** Filtres admis, recopiés depuis l'URL de la page vers l'API (valeurs vides retirées). */
export const filterKeys = ['from', 'to', 'shop_id', 'courier_id', 'payment_method', 'status'] as const;
export function filterQuery(sp: Partial<Record<(typeof filterKeys)[number], string>>): URLSearchParams {
  const q = new URLSearchParams();
  for (const k of filterKeys) if (sp[k]) q.set(k, String(sp[k]));
  return q;
}

/**
 * CSV pour Excel (pt/fr) : séparateur « ; », BOM UTF-8, montants en entiers (XOF),
 * dates en heure de Bissau (UTC). Les cellules qui commencent par = + - @ sont neutralisées.
 */
export function toCsv(type: ReportType, rows: ReportRow[], locale: string): string {
  const cols = columns[type];
  const cell = (v: string) => {
    const safe = /^[=+\-@\t\r]/.test(v) && !/^-?\d+$/.test(v) ? `'${v}` : v;
    return /[";\n\r]/.test(safe) ? `"${safe.replace(/"/g, '""')}"` : safe;
  };
  const lines = [cols.map((c) => cell(tr(locale, c)))];
  for (const r of rows) lines.push(cols.map((c) => cell(cellText(locale, r[c] ?? null, c))));
  return '﻿' + lines.map((l) => l.join(';')).join('\r\n') + '\r\n';
}
