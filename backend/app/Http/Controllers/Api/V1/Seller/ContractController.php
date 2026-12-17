<?php

namespace App\Http\Controllers\Api\V1\Seller;

use App\Http\Controllers\Controller;
use App\Http\Resources\SellerAgreementResource;
use App\Models\SellerAgreement;
use App\Models\Shop;
use App\Services\SellerContractService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\URL;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/**
 * Contrat vendeur : lecture dans les trois langues, acceptation (case cochée + nom), copie PDF.
 */
class ContractController extends Controller
{
    public function __construct(private SellerContractService $contracts) {}

    /** Texte en vigueur dans les trois langues, et l'acceptation du vendeur s'il y en a une. */
    public function show(Request $request): JsonResponse
    {
        $shop = $request->user()->shops()->with('agreement')->first();
        $texts = [];
        foreach ($this->contracts->locales() as $locale) {
            $texts[$locale] = $this->contracts->text($locale, $shop);
        }

        return response()->json([
            'data' => [
                'version' => $this->contracts->version(),
                'texts' => $texts,
                'accepted' => $shop?->agreement ? new SellerAgreementResource($shop->agreement) : null,
                'needs_acceptance' => ! $shop?->hasCurrentAgreement(),
            ],
        ]);
    }

    /** Texte en vigueur pour une personne qui n'a pas encore de compte (formulaire d'inscription). */
    public function publicShow(): JsonResponse
    {
        $texts = [];
        foreach ($this->contracts->locales() as $locale) {
            $texts[$locale] = $this->contracts->text($locale);
        }

        return response()->json(['data' => ['version' => $this->contracts->version(), 'texts' => $texts, 'accepted' => null, 'needs_acceptance' => true]]);
    }

    public function accept(Request $request): JsonResponse
    {
        $shop = $this->ownShop($request);
        $data = $request->validate([
            'version' => ['required', 'string'],
            'locale' => ['required', Rule::in($this->contracts->locales())],
            'signer_name' => ['required', 'string', 'min:3', 'max:120'],
            'accepted' => ['accepted'],
            'channel' => ['nullable', Rule::in(['app-vendeur', 'web'])],
        ]);

        // le vendeur a lu une version qui n'est plus la bonne (mise à jour entre-temps)
        if ($data['version'] !== $this->contracts->version()) {
            throw ValidationException::withMessages(['version' => __('contracts.version_changed')]);
        }

        $agreement = $this->contracts->accept(
            $shop,
            $request->user(),
            $data['locale'],
            trim($data['signer_name']),
            $request->ip(),
            $request->userAgent(),
            $data['channel'] ?? null,
        );

        return (new SellerAgreementResource($agreement))
            ->response()
            ->setStatusCode($agreement->wasRecentlyCreated ? 201 : 200);
    }

    /** Copie PDF du dernier contrat accepté. */
    public function copy(Request $request): Response
    {
        return $this->pdfResponse($this->ownAgreement($request));
    }

    /**
     * Lien temporaire (15 min) vers la copie PDF, sans jeton : l'app l'ouvre dans le navigateur du téléphone,
     * qui la télécharge.
     */
    public function copyLink(Request $request): JsonResponse
    {
        $agreement = $this->ownAgreement($request);
        $url = URL::temporarySignedRoute('contracts.copy', now()->addMinutes(15), ['agreement' => $agreement->id]);

        return response()->json(['url' => $url]);
    }

    /** Route signée (lien de copyLink). */
    public function signedCopy(SellerAgreement $agreement): Response
    {
        return $this->pdfResponse($agreement);
    }

    private function pdfResponse(SellerAgreement $agreement): Response
    {
        return response($this->contracts->pdf($agreement), 200, [
            'Content-Type' => 'application/pdf',
            'Content-Disposition' => 'attachment; filename="'.$this->contracts->filename($agreement).'"',
            'Cache-Control' => 'private, no-store',
        ]);
    }

    private function ownShop(Request $request): Shop
    {
        return $request->user()->shops()->first() ?? abort(404, __('contracts.no_shop'));
    }

    private function ownAgreement(Request $request): SellerAgreement
    {
        return $this->ownShop($request)->agreement ?? abort(404, __('contracts.not_accepted'));
    }
}
