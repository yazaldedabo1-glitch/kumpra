'use client';
// Bouton « Imprimer / PDF » : la boîte d'impression du navigateur permet d'enregistrer en PDF.
export function PrintButton({ label }: { label: string }) {
  return <button type="button" className="btn btn-outline btn-sm" onClick={() => window.print()}>{label}</button>;
}
