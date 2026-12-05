import type { Product } from '@/lib/catalog.ts';
import { Icon } from './Icon.tsx';

// Photo réelle du vendeur (WebP compressé par l'API) ou motif d'attente.
export function Photo({ product, icon, thumb = false }: { product: Product; icon: string; thumb?: boolean }) {
  const image = product.images[0];
  if (image) {
    // eslint-disable-next-line @next/next/no-img-element
    return <img className="photo" src={thumb ? image.thumbUrl : image.url} alt={product.name} width={image.width} height={image.height} loading="lazy" decoding="async" />;
  }
  return (
    <div className="photo placeholder" role="img" aria-label={product.name}>
      <Icon name={icon} size={thumb ? 30 : 56} />
    </div>
  );
}
