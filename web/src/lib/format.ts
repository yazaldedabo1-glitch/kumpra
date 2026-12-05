// Montants en francs CFA (entiers, sans décimales), séparateur de milliers : espace fine insécable.
export function fcfa(amount: number): string {
  const digits = Math.round(amount).toString();
  return digits.replace(/\B(?=(\d{3})+(?!\d))/g, ' ') + ' FCFA';
}

// Lien WhatsApp « click to chat » avec message prérempli.
export function whatsappLink(number: string, message: string): string {
  return `https://wa.me/${number.replace(/\D/g, '')}?text=${encodeURIComponent(message)}`;
}
