<?php

namespace App\Services\Recommendations;

use App\Models\Product;
use App\Models\ProductEvent;
use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

/**
 * Suggestions de produits (docs/suggestions.md).
 *
 * Apprentissage (train, chaque heure) : filtrage collaboratif « produit à produit ». Chaque client
 * (compte ou visiteur anonyme) est une ligne de notes implicites : produit vu 1, mis au panier 3,
 * favori 4, acheté 5. Deux produits sont proches quand les mêmes clients s'y intéressent
 * (similarité cosinus, atténuée quand peu de clients les partagent).
 *
 * Suggestions (forActor) : on part de ce que le client a regardé, aimé, acheté et cherché récemment
 * (les gestes anciens comptent moins), on ajoute les produits proches, ceux de ses rayons préférés et
 * ceux qui répondent à ses recherches, puis on complète avec les plus populaires.
 */
class Recommender
{
    /** Poids de chaque geste (note implicite). */
    public const WEIGHTS = ['view' => 1.0, 'cart' => 3.0, 'favorite' => 4.0, 'purchase' => 5.0];

    /** Un geste perd la moitié de son poids en HALF_LIFE_DAYS jours. */
    private const HALF_LIFE_DAYS = 14;

    /** Produits proches gardés par produit. */
    private const NEIGHBOURS = 20;

    /** Gestes d'un même client pris en compte à l'apprentissage (les plus forts). */
    private const MAX_ITEMS_PER_ACTOR = 60;

    /** Atténuation des paires partagées par peu de clients (n / (n + SHRINK)). */
    private const SHRINK = 2;

    /** Pas plus de N produits d'une même boutique dans une liste, pour varier. */
    private const PER_SHOP = 3;

    /**
     * Enregistre des gestes (envoyés par lot par l'app, qui les garde hors ligne).
     *
     * @param  array<int, array{type: string, product_id?: int|null, query?: string|null, at?: string|null}>  $events
     */
    public function record(?User $user, ?string $visitor, array $events): int
    {
        if (! $user && ! $visitor) {
            return 0;
        }
        $known = Product::whereIn('id', collect($events)->pluck('product_id')->filter()->unique())->pluck('id')->flip();
        $now = now();
        $rows = [];
        foreach ($events as $event) {
            $productId = $event['product_id'] ?? null;
            $query = isset($event['query']) ? mb_substr(trim(mb_strtolower($event['query'])), 0, 100) : null;
            if ($event['type'] === 'search' ? ($query === null || mb_strlen($query) < 2) : ! isset($known[$productId])) {
                continue;
            }
            // heure du geste fait hors ligne : entre il y a 7 jours et maintenant
            $at = isset($event['at']) ? Carbon::parse($event['at'])->max($now->copy()->subDays(7))->min($now) : $now;
            $rows[] = [
                'user_id' => $user?->id,
                'visitor_id' => $visitor,
                'type' => $event['type'],
                'product_id' => $event['type'] === 'search' ? null : $productId,
                'query' => $event['type'] === 'search' ? $query : null,
                'created_at' => $at,
            ];
        }
        if ($rows !== []) {
            ProductEvent::insert($rows);
        }
        if ($user && $visitor) {
            $this->claimVisitor($user, $visitor);
        }

        return count($rows);
    }

    /** Après connexion : les gestes faits sans compte sur ce téléphone ou ce navigateur rejoignent le compte. */
    public function claimVisitor(User $user, string $visitor): void
    {
        ProductEvent::where('visitor_id', $visitor)->whereNull('user_id')->update(['user_id' => $user->id]);
    }

    /** Efface l'historique de navigation (bouton « Effacer mon historique », refus des cookies). */
    public function forget(?User $user, ?string $visitor): void
    {
        if ($user) {
            ProductEvent::where('user_id', $user->id)->delete();
        }
        if ($visitor) {
            ProductEvent::where('visitor_id', $visitor)->delete();
        }
    }

    /** Efface les gestes plus vieux que la durée de conservation. */
    public function prune(): int
    {
        return ProductEvent::where('created_at', '<', now()->subDays(config('kumpra.recommendations.keep_days')))->delete();
    }

    /** Apprend les produits proches ; renvoie le nombre de paires gardées. */
    public function train(): int
    {
        // 1. notes implicites : client => [produit => note la plus forte]
        $ratings = [];
        $rate = function (string $actor, int $product, float $weight) use (&$ratings) {
            $ratings[$actor][$product] = max($ratings[$actor][$product] ?? 0, $weight);
        };

        ProductEvent::query()
            ->whereNotNull('product_id')
            ->where('created_at', '>=', now()->subDays(config('kumpra.recommendations.keep_days')))
            ->select(['id', 'user_id', 'visitor_id', 'product_id', 'type'])
            ->lazyById(5000)
            ->each(fn ($e) => $rate($e->user_id ? 'u'.$e->user_id : 'v'.$e->visitor_id, $e->product_id, self::WEIGHTS[$e->type] ?? 1.0));

        DB::table('favorites')->select(['user_id', 'product_id'])->orderBy('id')
            ->each(fn ($f) => $rate('u'.$f->user_id, $f->product_id, self::WEIGHTS['favorite']));

        $this->purchases()->select(['orders.user_id', 'product_variants.product_id'])->distinct()->get()
            ->each(fn ($p) => $rate('u'.$p->user_id, $p->product_id, self::WEIGHTS['purchase']));

        // 2. normes des produits et produits scalaires des paires vues par un même client
        $norms = [];
        $dots = [];
        $shared = [];
        foreach ($ratings as $items) {
            arsort($items);
            $items = array_slice($items, 0, self::MAX_ITEMS_PER_ACTOR, true);
            $ids = array_keys($items);
            foreach ($items as $id => $w) {
                $norms[$id] = ($norms[$id] ?? 0) + $w * $w;
            }
            for ($a = 0, $n = count($ids); $a < $n; $a++) {
                for ($b = $a + 1; $b < $n; $b++) {
                    [$i, $j] = $ids[$a] < $ids[$b] ? [$ids[$a], $ids[$b]] : [$ids[$b], $ids[$a]];
                    $dots[$i][$j] = ($dots[$i][$j] ?? 0) + $items[$i] * $items[$j];
                    $shared[$i][$j] = ($shared[$i][$j] ?? 0) + 1;
                }
            }
        }
        unset($ratings);

        // 3. similarité cosinus atténuée, N voisins les plus proches par produit
        $neighbours = [];
        foreach ($dots as $i => $row) {
            foreach ($row as $j => $dot) {
                $n = $shared[$i][$j];
                $score = $dot / sqrt($norms[$i] * $norms[$j]) * ($n / ($n + self::SHRINK));
                $neighbours[$i][$j] = $score;
                $neighbours[$j][$i] = $score;
            }
        }
        unset($dots, $shared);

        $rows = [];
        foreach ($neighbours as $i => $row) {
            arsort($row);
            foreach (array_slice($row, 0, self::NEIGHBOURS, true) as $j => $score) {
                $rows[] = ['product_id' => $i, 'similar_product_id' => $j, 'score' => round($score, 5)];
            }
        }

        DB::transaction(function () use ($rows) {
            DB::table('product_similarities')->delete();
            foreach (array_chunk($rows, 1000) as $chunk) {
                DB::table('product_similarities')->insert($chunk);
            }
        });
        Cache::forget('recommendations.popular');

        return count($rows);
    }

    /**
     * Suggestions « Para si » d'un client connecté et/ou d'un visiteur anonyme.
     *
     * @return Collection<int, Product>
     */
    public function forActor(?User $user, ?string $visitor, int $limit = 20): Collection
    {
        $now = now();
        $decay = fn ($at) => 0.5 ** (abs($now->diffInSeconds($at)) / 86400 / self::HALF_LIFE_DAYS);

        // profil : produit => intérêt (gestes récents), recherches récentes
        $profile = [];
        $searches = [];
        $add = function (int $product, float $value) use (&$profile) {
            $profile[$product] = ($profile[$product] ?? 0) + $value;
        };

        if ($user || $visitor) {
            ProductEvent::query()
                ->where(fn ($q) => $q
                    ->when($user, fn ($q) => $q->orWhere('user_id', $user->id))
                    ->when($visitor, fn ($q) => $q->orWhere('visitor_id', $visitor)))
                ->where('created_at', '>=', $now->copy()->subDays(60))
                ->latest('created_at')->latest('id')->limit(300)
                ->get(['type', 'product_id', 'query', 'created_at'])
                ->each(function ($e) use ($add, $decay, &$searches) {
                    if ($e->type === 'search') {
                        $searches[$e->query] = max($searches[$e->query] ?? 0, $decay($e->created_at));
                    } elseif ($e->product_id) {
                        $add($e->product_id, (self::WEIGHTS[$e->type] ?? 1.0) * $decay($e->created_at));
                    }
                });
        }

        $bought = [];
        if ($user) {
            DB::table('favorites')->where('user_id', $user->id)->get(['product_id', 'created_at'])
                ->each(fn ($f) => $add($f->product_id, self::WEIGHTS['favorite'] * $decay($f->created_at)));
            $this->purchases()->where('orders.user_id', $user->id)
                ->get(['product_variants.product_id', 'orders.created_at'])
                ->each(function ($p) use ($add, $decay, &$bought) {
                    $bought[$p->product_id] = true;
                    $add($p->product_id, self::WEIGHTS['purchase'] * $decay($p->created_at));
                });
        }

        $candidates = [];
        $suggest = function (int $product, float $value) use (&$candidates) {
            $candidates[$product] = ($candidates[$product] ?? 0) + $value;
        };

        if ($profile !== []) {
            arsort($profile);
            $profile = array_slice($profile, 0, 50, true);
            $max = max($profile);

            // produits proches de ce qui l'intéresse (filtrage collaboratif)
            DB::table('product_similarities')->whereIn('product_id', array_keys($profile))
                ->get(['product_id', 'similar_product_id', 'score'])
                ->each(fn ($s) => $suggest($s->similar_product_id, $profile[$s->product_id] / $max * $s->score));

            // ses rayons préférés : les produits populaires de ces catégories (contenu)
            $categories = [];
            foreach (Product::whereIn('id', array_keys($profile))->pluck('category_id', 'id') as $id => $category) {
                $categories[$category] = ($categories[$category] ?? 0) + $profile[$id];
            }
            arsort($categories);
            $topCategory = max($categories);
            $popular = $this->popularity();
            foreach (Product::visible()->whereIn('category_id', array_keys(array_slice($categories, 0, 3, true)))->pluck('category_id', 'id') as $id => $category) {
                $suggest($id, 0.25 * $categories[$category] / $topCategory * (0.5 + 0.5 * ($popular[$id] ?? 0)));
            }
        }

        // ce qu'il a cherché récemment
        arsort($searches);
        foreach (array_slice($searches, 0, 5, true) as $query => $weight) {
            foreach (Product::search((string) $query)->take(10)->keys()->values() as $rank => $id) {
                $suggest((int) $id, 0.5 * $weight * (1 - $rank / 10));
            }
        }

        // déjà achetés : pas suggérés ; déjà vus : passent après les découvertes
        foreach ($candidates as $id => $score) {
            if (isset($bought[$id])) {
                unset($candidates[$id]);
            } elseif (isset($profile[$id])) {
                $candidates[$id] = $score * 0.3;
            }
        }

        return $this->rank($candidates, $limit, exclude: array_keys($bought));
    }

    /**
     * Produits semblables à une fiche : appris des clients, complétés par la même catégorie au prix le plus proche.
     *
     * @return Collection<int, Product>
     */
    public function similarTo(Product $product, int $limit = 12): Collection
    {
        $candidates = DB::table('product_similarities')->where('product_id', $product->id)
            ->pluck('score', 'similar_product_id')->map(fn ($s) => 1 + (float) $s)->all();

        if (count($candidates) < $limit) {
            $price = (int) $product->variants()->min('price');
            $minPrice = '(select min(price) from product_variants where product_variants.product_id = products.id and product_variants.deleted_at is null)';
            Product::visible()->where('category_id', $product->category_id)->whereKeyNot($product->id)
                ->orderByRaw("abs({$minPrice} - ?)", [$price])->limit($limit * 2)->pluck('id')
                ->each(function ($id, $rank) use (&$candidates, $limit) {
                    $candidates[$id] ??= 0.5 * (1 - $rank / ($limit * 2));
                });
        }

        return $this->rank($candidates, $limit, exclude: [$product->id], fill: false);
    }

    /**
     * Charge les produits visibles et en stock, du meilleur score au moins bon, quelques-uns par boutique,
     * puis complète avec les plus populaires.
     *
     * @param  array<int, float>  $candidates
     * @param  int[]  $exclude
     * @return Collection<int, Product>
     */
    private function rank(array $candidates, int $limit, array $exclude = [], bool $fill = true): Collection
    {
        arsort($candidates);
        if ($fill) {
            foreach ($this->popularity() as $id => $score) {
                $candidates[$id] ??= 0.001 * $score; // derrière les vraies suggestions
            }
        }
        foreach ($exclude as $id) {
            unset($candidates[$id]);
        }
        $ids = array_slice(array_keys($candidates), 0, $limit * 4);

        $products = Product::visible()->withRating()->with(['variants', 'images', 'shop'])
            ->whereIn('products.id', $ids)
            ->whereHas('variants', fn ($q) => $q->where('stock', '>', 0))
            ->get()->sortByDesc(fn ($p) => $candidates[$p->id])->values();

        $perShop = [];
        $picked = $products->filter(function ($p) use (&$perShop) {
            return ($perShop[$p->shop_id] = ($perShop[$p->shop_id] ?? 0) + 1) <= self::PER_SHOP;
        });
        // pas assez de boutiques différentes : on reprend les produits écartés plutôt qu'une liste trop courte
        if ($picked->count() < $limit) {
            $picked = $picked->concat($products->diffKeys($picked));
        }

        return $picked->take($limit)->values();
    }

    /**
     * Popularité de 0 à 1 (ventes des 90 derniers jours, vues des 30 derniers, favoris), gardée 10 minutes.
     *
     * @return array<int, float>
     */
    public function popularity(): array
    {
        return Cache::remember('recommendations.popular', 600, function () {
            $scores = [];
            $this->purchases()->where('orders.created_at', '>=', now()->subDays(90))
                ->groupBy('product_variants.product_id')
                ->selectRaw('product_variants.product_id as id, sum(order_items.quantity) as n')->get()
                ->each(function ($r) use (&$scores) {
                    $scores[$r->id] = ($scores[$r->id] ?? 0) + 5 * $r->n;
                });
            ProductEvent::where('type', 'view')->where('created_at', '>=', now()->subDays(30))
                ->groupBy('product_id')->selectRaw('product_id as id, count(*) as n')->get()
                ->each(function ($r) use (&$scores) {
                    $scores[$r->id] = ($scores[$r->id] ?? 0) + $r->n;
                });
            DB::table('favorites')->groupBy('product_id')->selectRaw('product_id as id, count(*) as n')->get()
                ->each(function ($r) use (&$scores) {
                    $scores[$r->id] = ($scores[$r->id] ?? 0) + 3 * $r->n;
                });
            // produits récents sans historique : un petit bonus pour qu'ils aient leur chance
            Product::visible()->where('published_at', '>=', now()->subDays(14))->pluck('id')
                ->each(function ($id) use (&$scores) {
                    $scores[$id] = ($scores[$id] ?? 0) + 2;
                });

            arsort($scores);
            $scores = array_slice($scores, 0, 200, true);
            $max = $scores === [] ? 1 : max($scores);

            return array_map(fn ($s) => $s / $max, $scores);
        });
    }

    /** Lignes de commande achetées (commandes non annulées ni retournées). */
    private function purchases()
    {
        return DB::table('order_items')
            ->join('orders', 'orders.id', '=', 'order_items.order_id')
            ->join('product_variants', 'product_variants.id', '=', 'order_items.product_variant_id')
            ->whereNotIn('orders.status', ['cancelled', 'returned'])
            ->whereNotIn('order_items.status', ['cancelled', 'returned']);
    }
}
