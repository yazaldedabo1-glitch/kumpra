// Icônes au trait (remplacent les emoji provisoires des maquettes).
const paths: Record<string, string> = {
  phone: 'M8 2h8a2 2 0 0 1 2 2v16a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2zM11 18h2',
  moda: 'M12 6a2 2 0 1 1 2-2M12 6v2L3 15h18l-9-7',
  beleza: 'M12 21c-4 0-7-3-7-7 3 0 7 2 7 7zm0 0c4 0 7-3 7-7-3 0-7 2-7 7zm0 0V9m0 0c-2-2-2-4 0-6 2 2 2 4 0 6z',
  casa: 'M3 11l9-7 9 7M5 10v10h14V10M10 20v-6h4v6',
  check: 'M5 12l5 5L20 7',
  moto: 'M5 17a3 3 0 1 0 0-.01M19 17a3 3 0 1 0 0-.01M8 17h6l3-6h-4l-2-3H8M14 11l-3 6',
  cash: 'M3 7h18v10H3zM12 9.5a2.5 2.5 0 1 1 0 5 2.5 2.5 0 0 1 0-5zM6 10v4M18 10v4',
  camera: 'M4 8h3l2-3h6l2 3h3v11H4zM12 10a3.5 3.5 0 1 1 0 7 3.5 3.5 0 0 1 0-7z',
  pin: 'M12 21s-7-6.2-7-11a7 7 0 0 1 14 0c0 4.8-7 11-7 11zM12 7.5a2.5 2.5 0 1 1 0 5 2.5 2.5 0 0 1 0-5z',
  star: 'M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z',
  whatsapp: 'M4 20l1.3-3.9A8 8 0 1 1 8 18.8L4 20zM9 8.5c0 3.5 3 6.5 6.5 6.5l1-1.5-2-1-1 1c-1-.5-2-1.5-2.5-2.5l1-1-1-2L9 8.5z',
  share: 'M18 8a3 3 0 1 0-2.8-4M6 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6zm12 6a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM8.6 10.5l6.8-4M8.6 13.5l6.8 4',
  store: 'M4 9l1.5-5h13L20 9M4 9v11h16V9M4 9h16M9 20v-6h6v6',
  // menu et tableau de l'administration
  grid: 'M4 4h7v9H4zM13 4h7v5h-7zM13 11h7v9h-7zM4 15h7v5H4z',
  box: 'M3 7l9-4 9 4v10l-9 4-9-4zM3 7l9 4 9-4M12 11v10',
  tag: 'M3 12V4h8l9 9-8 8zM7.5 7.5h.01',
  percent: 'M19 5L5 19M7 5a2 2 0 1 1 0 4 2 2 0 0 1 0-4zM17 15a2 2 0 1 1 0 4 2 2 0 0 1 0-4z',
  cart: 'M3 4h2l2.4 11h10.2L20 7H6.2M9 20h.01M17 20h.01',
  users: 'M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM2 21v-1a6 6 0 0 1 12 0v1M16 3.5a4 4 0 0 1 0 7.5M22 21v-1a6 6 0 0 0-4-5.6',
  chart: 'M4 20V10M10 20V4M16 20v-7M22 20H2',
  payout: 'M3 7h18v10H3zM12 10v4M10 12l2 2 2-2M17 12h.01M7 12h.01',
  search: 'M11 4a7 7 0 1 1 0 14 7 7 0 0 1 0-14zM21 21l-5-5',
  clock: 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 7v5l3 2',
  alert: 'M12 3l10 18H2zM12 10v4M12 17.5h.01',
  trend: 'M3 17l6-6 4 4 8-8M15 7h6v6',
  // icônes de catégories (choisies par l'admin)
  cozinha: 'M4 10h16v3a6 6 0 0 1-6 6h-4a6 6 0 0 1-6-6zM2 10h20M9 7c0-1 1-1 1-3M14 7c0-1 1-1 1-3',
  comida: 'M12 7c-3-3-8-1-8 4 0 5 4 9 8 9s8-4 8-9c0-5-5-7-8-4zM12 7c0-2 1-4 3-4',
  bebe: 'M10 2h4M9 5h6v3l1 2v10a2 2 0 0 1-2 2h-4a2 2 0 0 1-2-2V10l1-2zM8 14h8',
  desporto: 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18',
  informatica: 'M5 5h14v10H5zM2 19h20',
  ferramentas: 'M14.5 4.5a4 4 0 0 0 5 5L10 19a2.1 2.1 0 0 1-3-3l9.5-9.5a4 4 0 0 1-2-2z',
  livros: 'M4 4h6a2 2 0 0 1 2 2v14a2 2 0 0 0-2-2H4zM20 4h-6a2 2 0 0 0-2 2v14a2 2 0 0 1 2-2h6z',
  auto: 'M3 13l2-5h14l2 5v5H3zM3 13h18M7 18v2M17 18v2M7 15.5h.01M17 15.5h.01',
  saude: 'M9 3h6v6h6v6h-6v6H9v-6H3V9h6z',
  presentes: 'M3 8h18v4H3zM5 12v9h14v-9M12 8v13M12 8C10 4 6 4 6 7s6 1 6 1zm0 0c2-4 6-4 6-1s-6 1-6 1z',
  outros: 'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z',
};

/** Icônes proposées à l'admin pour une catégorie (mêmes clés que l'API et les apps). */
export const CATEGORY_ICONS = ['phone', 'moda', 'beleza', 'casa', 'cozinha', 'comida', 'bebe', 'desporto', 'informatica', 'ferramentas', 'livros', 'auto', 'saude', 'presentes', 'outros'] as const;

export function Icon({ name, size = 20, className }: { name: string; size?: number; className?: string }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={1.8} strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" className={className}>
      <path d={paths[name] ?? paths.store} />
    </svg>
  );
}
