<?php

namespace App\Http\Controllers\Api\V1\Seller;

use App\Enums\IdentityDocumentType;
use App\Enums\ShopStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\ShopIdentityResource;
use App\Models\Shop;
use App\Services\ShopIdentityService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/**
 * Dossier d'identité du vendeur : type de pièce, photos recto/verso, selfie vidéo de 3 s.
 * Chaque fichier peut être envoyé seul (réseau lent, limite de taille par requête).
 */
class IdentityController extends Controller
{
    public function __construct(private ShopIdentityService $identities) {}

    public function show(Request $request): ShopIdentityResource
    {
        return new ShopIdentityResource($this->identities->identityFor($this->ownShop($request)));
    }

    public function store(Request $request): JsonResponse
    {
        $shop = $this->ownShop($request);

        // une fois la boutique validée, le dossier sert de preuve : il ne change plus
        abort_if(in_array($shop->status, [ShopStatus::Verified, ShopStatus::Suspended], true), 403, __('shops.identity_locked'));

        $config = config('kumpra.identity');
        $data = $request->validate([
            'document_type' => ['sometimes', Rule::enum(IdentityDocumentType::class)],
            'document_number' => ['nullable', 'string', 'max:40'],
            'front' => ['sometimes', 'image', 'mimes:jpeg,png,webp', 'max:'.$config['max_image_kb']],
            'back' => ['sometimes', 'image', 'mimes:jpeg,png,webp', 'max:'.$config['max_image_kb']],
            'selfie' => ['sometimes', 'file', 'mimetypes:video/mp4,video/webm,video/x-matroska,video/quicktime,video/3gpp,audio/webm', 'max:'.$config['max_video_kb']],
        ]);

        if ($data === []) {
            throw ValidationException::withMessages(['document_type' => __('shops.identity_empty')]);
        }

        $identity = $this->identities->identityFor($shop);

        if (array_key_exists('document_type', $data)) {
            $identity->document_type = $data['document_type'];
        }
        if (array_key_exists('document_number', $data)) {
            $identity->document_number = $data['document_number'] ? trim($data['document_number']) : null;
        }
        foreach (['front', 'back'] as $side) {
            if ($request->hasFile($side)) {
                $this->identities->storeImage($identity, $side, $request->file($side));
            }
        }
        if ($request->hasFile('selfie')) {
            $this->identities->storeVideo($identity, $request->file('selfie'));
        }

        $identity->submitted_at = $identity->isComplete() ? now() : null;

        DB::transaction(function () use ($identity, $shop) {
            $identity->save();

            // un dossier corrigé après un refus repart en examen, comme une boutique modifiée
            if ($shop->status === ShopStatus::Rejected && $identity->isComplete()) {
                $shop->update(['status' => ShopStatus::Pending, 'status_reason' => null]);
            }
        });

        return (new ShopIdentityResource($identity))->response()->setStatusCode(200);
    }

    private function ownShop(Request $request): Shop
    {
        return $request->user()->shops()->first() ?? abort(404, __('shops.not_found'));
    }
}
