import type { NextConfig } from 'next';

const config: NextConfig = {
  poweredByHeader: false,
  // photos produit envoyées par les formulaires (jusqu'à 8 × 8 Mo, comme l'API)
  experimental: { serverActions: { bodySizeLimit: '70mb' } },
  // en-têtes de sécurité sur toutes les pages (vitrine, espace vendeur, admin)
  async headers() {
    const headers = [
      { key: 'X-Content-Type-Options', value: 'nosniff' },
      { key: 'X-Frame-Options', value: 'DENY' },
      { key: 'Referrer-Policy', value: 'strict-origin-when-cross-origin' },
      // caméra et micro pour ce site seulement (jamais pour un cadre externe) : selfie vidéo
      // de vérification d'identité du vendeur. La règle vaut pour la page chargée en premier,
      // pas pour celle où l'on arrive par un lien interne, d'où une règle commune à tout le site.
      { key: 'Permissions-Policy', value: 'camera=(self), microphone=(self), geolocation=()' },
    ];
    // HTTPS obligatoire pendant un an une fois en ligne (ignoré par le navigateur en http://localhost)
    if (process.env.NODE_ENV === 'production') {
      headers.push({ key: 'Strict-Transport-Security', value: 'max-age=31536000; includeSubDomains' });
    }
    return [{ source: '/:path*', headers }];
  },
  async redirects() {
    return [{ source: '/', destination: '/pt', permanent: false }];
  },
};

export default config;
