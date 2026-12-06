<?php

namespace App\Http\Resources;

use App\Models\Review;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Review */
class ReviewResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $admin = $request->is('api/v1/admin/*');

        return [
            'id' => $this->id,
            'rating' => $this->rating,
            'comment' => $this->comment,
            // en public, seulement le prénom : « Aissatu B. »
            'author' => $this->whenLoaded('author', fn () => $admin ? ['id' => $this->author->id, 'name' => $this->author->name, 'phone' => $this->author->phone] : self::shortName($this->author->name)),
            'verified_purchase' => $this->order_item_id !== null,
            'status' => $this->when($admin, $this->status),
            'product' => $this->when($admin && $this->relationLoaded('product'), fn () => ['id' => $this->product->id, 'slug' => $this->product->slug, 'name' => $this->product->name]),
            'created_at' => $this->created_at,
        ];
    }

    public static function shortName(?string $name): string
    {
        $parts = preg_split('/\s+/', trim((string) $name), -1, PREG_SPLIT_NO_EMPTY);
        if (! $parts) {
            return 'Cliente';
        }

        return count($parts) > 1 ? $parts[0].' '.mb_substr(end($parts), 0, 1).'.' : $parts[0];
    }
}
