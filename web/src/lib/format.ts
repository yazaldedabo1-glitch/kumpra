// Montants en francs CFA (entiers, sans décimales), séparateur de milliers : espace fine insécable.
export function fcfa(amount: number): string {
  const digits = Math.round(amount).toString();
  return digits.replace(/\B(?=(\d{3})+(?!\d))/g, ' ') + ' FCFA';
}

// Lien WhatsApp « click to chat » avec message prérempli.
export function whatsappLink(number: string, message: string): string {
  return `https://wa.me/${number.replace(/\D/g, '')}?text=${encodeURIComponent(message)}`;
}

// Durée de livraison lisible : « 45 min – 2 h », « 1–2 h », « 1 h 30 – 3 h ».
export function durationRange(min: number, max: number): string {
  const one = (m: number) => (m < 60 ? `${m} min` : m % 60 ? `${Math.floor(m / 60)} h ${m % 60}` : `${m / 60} h`);
  if (min >= 60 && max >= 60 && min % 60 === 0 && max % 60 === 0) return min === max ? `${min / 60} h` : `${min / 60}–${max / 60} h`;
  if (max < 60) return min === max ? `${min} min` : `${min}–${max} min`;
  return min === max ? one(min) : `${one(min)} – ${one(max)}`;
}
