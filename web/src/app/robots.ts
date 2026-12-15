import type { MetadataRoute } from 'next';
import { buildRobots } from '@/lib/seo.ts';
import { siteUrl } from '@/lib/site.ts';

export default function robots(): MetadataRoute.Robots {
  return buildRobots(siteUrl);
}
