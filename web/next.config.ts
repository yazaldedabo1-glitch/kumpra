import type { NextConfig } from 'next';

const config: NextConfig = {
  poweredByHeader: false,
  // photos produit envoyées par les formulaires (jusqu'à 8 × 8 Mo, comme l'API)
  experimental: { serverActions: { bodySizeLimit: '70mb' } },
  async redirects() {
    return [{ source: '/', destination: '/pt', permanent: false }];
  },
};

export default config;
