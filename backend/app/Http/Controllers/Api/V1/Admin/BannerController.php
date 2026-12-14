<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\BannerResource;
use App\Models\Banner;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Intervention\Image\Drivers\Gd\Driver;
use Intervention\Image\ImageManager;

/** Dashboard admin : bannières publicitaires de l'accueil (promotions). */
class BannerController extends Controller
{
    public function index(): AnonymousResourceCollection
    {
        return BannerResource::collection(Banner::with(['product.variants', 'product.images', 'product.shop'])->orderBy('position')->latest('id')->get());
    }

    public function store(Request $request): JsonResponse
    {
        $data = $this->validated($request, creating: true);
        $banner = Banner::create($this->withImage($request, $data));

        return (new BannerResource($banner))->response()->setStatusCode(201);
    }

    public function update(Request $request, Banner $banner): BannerResource
    {
        $data = $this->validated($request, creating: false);
        $old = $banner->image_path;
        $data = $this->withImage($request, $data);
        if ($request->boolean('remove_image')) {
            $data['image_path'] = null;
        }
        $banner->update($data);
        if ($old && $old !== $banner->image_path) {
            $this->disk()->delete($old);
        }

        return new BannerResource($banner);
    }

    public function destroy(Banner $banner): Response
    {
        if ($banner->image_path) {
            $this->disk()->delete($banner->image_path);
        }
        $banner->delete();

        return response()->noContent();
    }

    private function validated(Request $request, bool $creating): array
    {
        $required = $creating ? 'required' : 'sometimes';

        return $request->validate([
            'title' => [$required, 'string', 'min:2', 'max:80'],
            'subtitle' => ['nullable', 'string', 'max:140'],
            'cta' => ['nullable', 'string', 'max:30'],
            'color' => ['sometimes', 'regex:/^#[0-9A-Fa-f]{6}$/'],
            'link_type' => ['sometimes', Rule::in(Banner::LINK_TYPES)],
            'link_value' => ['nullable', 'required_if:link_type,category,product,search', 'string', 'max:120'],
            'position' => ['sometimes', 'integer', 'min:0', 'max:1000'],
            'is_active' => ['sometimes', 'boolean'],
            'starts_at' => ['nullable', 'date'],
            'ends_at' => ['nullable', 'date', 'after_or_equal:starts_at'],
            'image' => ['nullable', 'image', 'mimes:jpeg,png,webp', 'max:'.config('kumpra.images.max_upload_kb')],
            'remove_image' => ['sometimes', 'boolean'],
        ]);
    }

    /** Image redimensionnée (1200 px de large au plus) et recompressée en WebP, pour le réseau mobile. */
    private function withImage(Request $request, array $data): array
    {
        unset($data['image'], $data['remove_image']);
        // une date seule (formulaire) : la promotion dure jusqu'au soir de ce jour
        if (is_string($data['ends_at'] ?? null) && strlen($data['ends_at']) === 10) {
            $data['ends_at'] = Carbon::parse($data['ends_at'])->endOfDay();
        }
        $file = $request->file('image');
        if ($file instanceof UploadedFile) {
            $image = (new ImageManager(new Driver))->read($file->getRealPath())->orient()->scaleDown(1200, 600);
            $path = 'banners/'.Str::uuid().'.webp';
            $this->disk()->put($path, (string) $image->toWebp(config('kumpra.images.quality')), 'public');
            $data['image_path'] = $path;
        }

        return $data;
    }

    private function disk()
    {
        return Storage::disk(config('kumpra.images.disk'));
    }
}
