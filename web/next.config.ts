import type { NextConfig } from 'next';

// STATIC_EXPORT=1 : export HTML statique (préversion), sinon serveur Node (production).
const staticExport = process.env.STATIC_EXPORT === '1';

const config: NextConfig = {
  output: staticExport ? 'export' : undefined,
  trailingSlash: staticExport,
  poweredByHeader: false,
  images: { unoptimized: staticExport },
  ...(staticExport
    ? {}
    : {
        async redirects() {
          return [{ source: '/', destination: '/pt', permanent: false }];
        },
      }),
};

export default config;
