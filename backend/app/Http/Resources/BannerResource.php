<?php

namespace App\Http\Resources;

use App\Models\Banner;
use App\Services\ProductImageService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

/** @mixin Banner */
class BannerResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $promo = $this->promotion();

        return [
            'id' => $this->id,
            'source' => $this->product_id ? 'seller' : 'admin',
            'product_id' => $this->product_id,
            'title' => $promo['title'] ?? $this->title,
            'subtitle' => $promo['subtitle'] ?? $this->subtitle,
            'cta' => $promo['cta'] ?? $this->cta,
            'color' => $this->color,
            'image_url' => $promo['image_url'] ?? ($this->image_path ? Storage::disk(config('kumpra.images.disk'))->url($this->image_path) : null),
            'link_type' => $this->link_type,
            'link_value' => $this->link_value,
            'position' => $this->position,
            'is_active' => $this->is_active,
            'starts_at' => $this->starts_at,
            'ends_at' => $this->ends_at,
        ];
    }

    /**
     * Promotion vendeur : texte composé à partir du produit (prix à jour, langue du client), photo du produit.
     *
     * @return array{title: string, subtitle: string, cta: string, image_url: ?string}|null
     */
    private function promotion(): ?array
    {
        $product = $this->product_id ? $this->product : null;
        if (! $product) {
            return null;
        }
        $variant = $product->variants->sortBy('price')->first();
        $price = fn (?int $amount) => number_format((int) $amount, 0, ',', ' ');
        $image = $product->images->sortBy('position')->first();

        return [
            'title' => __('catalog.banner_promo_title', ['percent' => $this->discount_percent, 'name' => $product->name]),
            'subtitle' => $variant?->compare_at_price
                ? __('catalog.banner_promo_subtitle', ['price' => $price($variant->price), 'was' => $price($variant->compare_at_price), 'shop' => $product->shop?->name])
                : $product->shop?->name,
            'cta' => __('catalog.banner_promo_cta'),
            'image_url' => $image ? app(ProductImageService::class)->url($image->path) : null,
        ];
    }
}
