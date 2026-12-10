<?php

namespace App\Http\Resources;

use App\Models\Banner;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

/** @mixin Banner */
class BannerResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'subtitle' => $this->subtitle,
            'cta' => $this->cta,
            'color' => $this->color,
            'image_url' => $this->image_path ? Storage::disk(config('kumpra.images.disk'))->url($this->image_path) : null,
            'link_type' => $this->link_type,
            'link_value' => $this->link_value,
            'position' => $this->position,
            'is_active' => $this->is_active,
            'starts_at' => $this->starts_at,
            'ends_at' => $this->ends_at,
        ];
    }
}
