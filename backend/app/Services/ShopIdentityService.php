<?php

namespace App\Services;

use App\Models\Shop;
use App\Models\ShopIdentity;
use Illuminate\Contracts\Filesystem\Filesystem;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Intervention\Image\Drivers\Gd\Driver;
use Intervention\Image\ImageManager;

/**
 * Pièces d'identité et selfie vidéo des vendeurs, sur un disque privé.
 * Les photos sont redressées et réduites (lisibles, mais légères) ; la vidéo est gardée telle quelle.
 */
class ShopIdentityService
{
    public function identityFor(Shop $shop): ShopIdentity
    {
        return $shop->identity()->firstOrNew();
    }

    /** Remplace la photo « front » ou « back ». */
    public function storeImage(ShopIdentity $identity, string $side, UploadedFile $file): void
    {
        $config = config('kumpra.identity');
        $image = (new ImageManager(new Driver))->read($file->getRealPath())
            ->orient()
            ->scaleDown($config['image_max_px'], $config['image_max_px']);

        $path = $this->dir($identity).'/'.$side.'-'.Str::uuid().'.jpg';
        $this->disk()->put($path, (string) $image->toJpeg($config['image_quality']));
        $this->replace($identity, $side.'_path', $path);
    }

    public function storeVideo(ShopIdentity $identity, UploadedFile $file): void
    {
        $ext = match ($file->getMimeType()) {
            'video/webm', 'video/x-matroska', 'audio/webm' => 'webm',
            'video/quicktime' => 'mov',
            'video/3gpp' => '3gp',
            default => 'mp4',
        };
        $path = $this->disk()->putFileAs($this->dir($identity), $file, 'selfie-'.Str::uuid().'.'.$ext);
        $this->replace($identity, 'selfie_path', $path);
        $identity->selfie_mime = $file->getMimeType();
    }

    public function deleteFiles(ShopIdentity $identity): void
    {
        $this->disk()->delete(array_filter([$identity->front_path, $identity->back_path, $identity->selfie_path]));
    }

    public function disk(): Filesystem
    {
        return Storage::disk(config('kumpra.identity.disk'));
    }

    private function dir(ShopIdentity $identity): string
    {
        return 'identity/'.$identity->shop_id;
    }

    private function replace(ShopIdentity $identity, string $column, string $path): void
    {
        if ($identity->{$column}) {
            $this->disk()->delete($identity->{$column});
        }
        $identity->{$column} = $path;
    }
}
