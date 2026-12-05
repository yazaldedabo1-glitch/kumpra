import type { NextConfig } from 'next';

const config: NextConfig = {
  poweredByHeader: false,
  async redirects() {
    return [{ source: '/', destination: '/pt', permanent: false }];
  },
};

export default config;
