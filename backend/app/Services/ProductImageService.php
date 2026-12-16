<?php

namespace App\Services;

use App\Models\Product;
use App\Models\ProductImage;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Intervention\Image\Drivers\Gd\Driver;
use Intervention\Image\ImageManager;

/**
 * Photos produits : redimensionnées et recompressées en WebP pour économiser les données mobiles.
 * Deux tailles : « large » pour la fiche produit, « thumb » pour les listes.
 */
class ProductImageService
{
    public function store(Product $product, UploadedFile $file, ?int $variantId = null): ProductImage
    {
        $config = config('kumpra.images');
        $manager = new ImageManager(new Driver);
        $base = 'products/'.$product->id.'/'.Str::uuid();

        $large = $manager->read($file->getRealPath())->orient()->scaleDown($config['large'], $config['large']);
        $this->disk()->put($base.'.webp', (string) $large->toWebp($config['quality']), 'public');

        $thumb = $manager->read($file->getRealPath())->orient()->cover($config['thumb'], $config['thumb']);
        $this->disk()->put($base.'_thumb.webp', (string) $thumb->toWebp($config['quality']), 'public');

        return $product->images()->create([
            'product_variant_id' => $variantId,
            'path' => $base.'.webp',
            'width' => $large->width(),
            'height' => $large->height(),
            'position' => ($product->images()->max('position') ?? -1) + 1,
        ]);
    }

    public function delete(ProductImage $image): void
    {
        $this->disk()->delete([$image->path, self::thumbPath($image->path)]);
        $image->delete();
    }

    /**
     * Adresse publique d'une photo. Sur le disque local (« public »), l'adresse suit
     * le domaine et le protocole de la requête (url()) plutôt que APP_URL : si APP_URL
     * dit https alors que le site n'est servi qu'en http, les photos restaient cassées.
     * On lit la requête elle-même et pas url() : en production, URL::forceHttps()
     * imposerait https à url() même quand la requête est arrivée en http.
     */
    public function url(string $path): string
    {
        if (config('filesystems.disks.'.config('kumpra.images.disk').'.driver') === 'local') {
            // en console (tâches planifiées), Laravel fabrique la requête à partir d'APP_URL
            return request()->getSchemeAndHttpHost().'/storage/'.ltrim($path, '/');
        }

        return $this->disk()->url($path);
    }

    public static function thumbPath(string $path): string
    {
        return Str::replaceLast('.webp', '_thumb.webp', $path);
    }

    private function disk(): Filesystem
    {
        return Storage::disk(config('kumpra.images.disk'));
    }
}
