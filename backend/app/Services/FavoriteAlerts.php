<?php

namespace App\Services;

use App\Models\Product;
use App\Models\User;
use App\Services\Notifications\Notifier;
use Illuminate\Support\Facades\DB;

/**
 * Prévient les clients quand un produit de leurs favoris baisse de prix (promotion comprise).
 * Notification push uniquement : gratuite, jamais de SMS pour ce type de message.
 * Chaque favori garde un prix de référence ; on ne prévient que sous ce prix, une fois par baisse.
 */
class FavoriteAlerts
{
    public function __construct(private Notifier $notifier) {}

    /** Prix affiché sur la carte : le plus bas des variantes. */
    public function lowestPrice(Product $product): ?int
    {
        $price = $product->variants()->min('price');

        return $price === null ? null : (int) $price;
    }

    /** À l'ajout aux favoris : le prix actuel devient la référence. */
    public function remember(User $user, Product $product): void
    {
        DB::table('favorites')->where('user_id', $user->id)->where('product_id', $product->id)
            ->update(['alert_price' => $this->lowestPrice($product)]);
    }

    /** Après un changement de prix : renvoie le nombre de clients prévenus. */
    public function priceChanged(Product $product): int
    {
        if (! Product::visible()->whereKey($product->id)->exists()) {
            return 0;
        }
        $price = $this->lowestPrice($product);
        if ($price === null) {
            return 0;
        }

        $favorites = DB::table('favorites')->where('product_id', $product->id)
            ->where(fn ($q) => $q->whereNull('alert_price')->orWhere('alert_price', '!=', $price))
            ->get(['id', 'user_id', 'alert_price']);

        $sent = 0;
        foreach ($favorites as $favorite) {
            // la référence suit le prix (une hausse puis une nouvelle baisse donnera une nouvelle alerte)
            DB::table('favorites')->where('id', $favorite->id)->update(['alert_price' => $price]);
            if ($favorite->alert_price === null || $price >= $favorite->alert_price) {
                continue;
            }

            $user = User::find($favorite->user_id);
            if (! $user?->notify_favorites || ! $user->is_active) {
                continue;
            }
            $channel = $this->notifier->send($user->phone, $user->locale, 'favorites.push_price_drop', [
                'name' => $product->name,
                'price' => number_format($price, 0, ',', ' '),
                'was' => number_format((int) $favorite->alert_price, 0, ',', ' '),
                'product' => $product->slug,
            ], ['push']);
            $sent += $channel ? 1 : 0;
        }

        return $sent;
    }
}
