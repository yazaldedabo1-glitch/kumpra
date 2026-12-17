<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use App\Models\ProductEvent;
use App\Models\User;
use App\Services\Recommendations\Recommender;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Validation\Rule;

/**
 * Suggestions de produits (docs/suggestions.md). Fonctionne connecté (jeton Sanctum) ou non :
 * l'en-tête X-Visitor-Id porte l'identifiant anonyme du navigateur (cookie accepté) ou du téléphone.
 */
class RecommendationController extends Controller
{
    public function __construct(private Recommender $recommender) {}

    /** Gestes du client (produit vu, recherche, ajout au panier), par lot. */
    public function store(Request $request): Response
    {
        $data = $request->validate([
            'events' => ['required', 'array', 'min:1', 'max:50'],
            'events.*.type' => ['required', Rule::in(ProductEvent::TYPES)],
            'events.*.product_id' => ['nullable', 'integer'],
            'events.*.query' => ['nullable', 'string', 'max:100'],
            'events.*.at' => ['nullable', 'date'],
        ]);
        $this->recommender->record($this->user($request), $this->visitor($request), $data['events']);

        return response()->noContent();
    }

    /** Efface l'historique de navigation du compte et/ou de ce navigateur. */
    public function destroy(Request $request): Response
    {
        $this->recommender->forget($this->user($request), $this->visitor($request));

        return response()->noContent();
    }

    /** « Para si » : suggestions personnalisées, ou les plus populaires si personalized=0 ou sans historique. */
    public function index(Request $request): AnonymousResourceCollection
    {
        $data = $request->validate([
            'limit' => ['nullable', 'integer', 'min:1', 'max:40'],
            'personalized' => ['nullable', 'boolean'],
        ]);
        $personal = $data['personalized'] ?? true;
        $user = $personal ? $this->user($request) : null;
        $visitor = $personal ? $this->visitor($request) : null;
        if ($user && $visitor) {
            $this->recommender->claimVisitor($user, $visitor);
        }

        return ProductResource::collection($this->recommender->forActor($user, $visitor, $data['limit'] ?? 20));
    }

    /** Produits semblables à une fiche (les mêmes pour tous : la vitrine peut les mettre en cache). */
    public function similar(Request $request, string $slug): AnonymousResourceCollection
    {
        $data = $request->validate(['limit' => ['nullable', 'integer', 'min:1', 'max:24']]);
        $product = Product::visible()->where('slug', $slug)->firstOrFail();

        return ProductResource::collection($this->recommender->similarTo($product, (int) ($data['limit'] ?? 12)));
    }

    /** Client connecté si un jeton valide accompagne la requête (routes publiques). */
    private function user(Request $request): ?User
    {
        $user = auth('sanctum')->user();

        return $user instanceof User && $user->is_active ? $user : null;
    }

    private function visitor(Request $request): ?string
    {
        $id = $request->header('X-Visitor-Id');

        return is_string($id) && preg_match('/^[A-Za-z0-9-]{16,36}$/', $id) ? $id : null;
    }
}
