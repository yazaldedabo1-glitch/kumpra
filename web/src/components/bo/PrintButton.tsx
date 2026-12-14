'use client';
// Bouton « Imprimer / PDF » : la boîte d'impression du navigateur permet d'enregistrer en PDF.
export function PrintButton({ label, className = 'btn btn-outline btn-sm' }: { label: string; className?: string }) {
  return <button type="button" className={className} onClick={() => window.print()}>{label}</button>;
}
