import Link from 'next/link';

export default function NotFound() {
  return (
    <main className="wrap section">
      <h1>404</h1>
      <p className="muted">Página não encontrada · Page introuvable</p>
      <p><Link href="/pt">Kumpra</Link></p>
    </main>
  );
}
