<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\ShopStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\ShopResource;
use App\Models\Shop;
use App\Services\SellerContractService;
use App\Services\ShopIdentityService;
use App\Services\ShopReviewService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\Response;

/** Dashboard admin : validation des vendeurs. */
class ShopController extends Controller
{
    public function __construct(private ShopReviewService $review) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate([
            'status' => ['nullable', Rule::enum(ShopStatus::class)],
            'search' => ['nullable', 'string', 'max:100'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:200'],
        ]);

        $shops = Shop::with(['owner', 'identity', 'agreement'])
            ->when($request->status, fn ($q, $status) => $q->where('status', $status))
            ->when($request->search, fn ($q, $search) => $q->where(fn ($q) => $q
                ->where('name', 'like', "%{$search}%")
                ->orWhere('phone', 'like', "%{$search}%")))
            ->oldest() // les plus anciennes demandes d'abord
            ->paginate($request->integer('per_page', 20)); // liste déroulante « boutique » : jusqu'à 200

        return ShopResource::collection($shops);
    }

    public function show(Shop $shop): ShopResource
    {
        return new ShopResource($shop->load(['owner', 'identity', 'agreement']));
    }

    public function approve(Request $request, Shop $shop): ShopResource
    {
        return new ShopResource($this->review->approve($shop, $request->user())->load(['owner', 'identity', 'agreement']));
    }

    public function reject(Request $request, Shop $shop): ShopResource
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:255']]);

        return new ShopResource($this->review->reject($shop, $data['reason'])->load(['owner', 'identity', 'agreement']));
    }

    public function suspend(Request $request, Shop $shop): ShopResource
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:255']]);

        return new ShopResource($this->review->suspend($shop, $data['reason'])->load(['owner', 'identity', 'agreement']));
    }

    /**
     * Fichier du dossier d'identité (front, back ou selfie), réservé à l'admin.
     * Sur disque local, la réponse accepte les requêtes partielles (lecture de la vidéo sur iPhone).
     */
    public function identityFile(Shop $shop, string $file, ShopIdentityService $identities): Response
    {
        $path = $shop->identity?->{$file.'_path'};
        abort_unless($path && $identities->disk()->exists($path), 404);

        $headers = ['Cache-Control' => 'private, no-store', 'X-Content-Type-Options' => 'nosniff'];
        if ($file === 'selfie' && $shop->identity->selfie_mime) {
            $headers['Content-Type'] = $shop->identity->selfie_mime;
        }
        $disk = config('kumpra.identity.disk');

        if (config("filesystems.disks.{$disk}.driver") === 'local') {
            return response()->file($identities->disk()->path($path), $headers);
        }

        return $identities->disk()->response($path, null, $headers);
    }

    /** Copie PDF du contrat accepté par le vendeur (dernière version, ou ?version=…). */
    public function contract(Request $request, Shop $shop, SellerContractService $contracts): Response
    {
        $agreement = $request->filled('version')
            ? $shop->agreements()->where('version', $request->string('version'))->first()
            : $shop->agreement;
        abort_unless($agreement, 404, __('contracts.missing'));

        return response($contracts->pdf($agreement), 200, [
            'Content-Type' => 'application/pdf',
            'Content-Disposition' => 'inline; filename="'.$contracts->filename($agreement).'"',
            'Cache-Control' => 'private, no-store',
        ]);
    }
}
