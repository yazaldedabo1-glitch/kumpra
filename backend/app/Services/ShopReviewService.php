<?php

namespace App\Services;

use App\Enums\ShopStatus;
use App\Enums\UserRole;
use App\Models\Shop;
use App\Models\User;
use App\Services\Notifications\Notifier;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/** Décisions de l'admin sur les boutiques, avec SMS au vendeur. */
class ShopReviewService
{
    public function __construct(private Notifier $notifier) {}

    public function approve(Shop $shop, User $admin): Shop
    {
        $this->ensureStatus($shop, [ShopStatus::Pending, ShopStatus::Rejected, ShopStatus::Suspended]);

        DB::transaction(function () use ($shop, $admin) {
            $shop->update([
                'status' => ShopStatus::Verified,
                'status_reason' => null,
                'verified_at' => now(),
                'verified_by' => $admin->id,
            ]);

            if ($shop->owner->role === UserRole::Customer) {
                $shop->owner->update(['role' => UserRole::Seller]);
            }
        });

        $this->syncProducts($shop);
        $this->notify($shop, 'shops.sms_approved');

        return $shop;
    }

    public function reject(Shop $shop, string $reason): Shop
    {
        $this->ensureStatus($shop, [ShopStatus::Pending]);
        $shop->update(['status' => ShopStatus::Rejected, 'status_reason' => $reason]);
        $this->notify($shop, 'shops.sms_rejected', $reason);

        return $shop;
    }

    public function suspend(Shop $shop, string $reason): Shop
    {
        $this->ensureStatus($shop, [ShopStatus::Verified]);
        $shop->update(['status' => ShopStatus::Suspended, 'status_reason' => $reason]);
        $this->syncProducts($shop);
        $this->notify($shop, 'shops.sms_suspended', $reason);

        return $shop;
    }

    /** @param  array<int, ShopStatus>  $allowed */
    private function ensureStatus(Shop $shop, array $allowed): void
    {
        if (! in_array($shop->status, $allowed, true)) {
            throw ValidationException::withMessages([
                'status' => __('shops.invalid_transition', ['status' => $shop->status->value]),
            ]);
        }
    }

    private function notify(Shop $shop, string $key, ?string $reason = null): void
    {
        $owner = $shop->owner;
        $this->notifier->send($owner->phone, $owner->locale, $key, ['shop' => $shop->name, 'reason' => $reason]);
    }

    /** Les produits d'une boutique suspendue disparaissent de la recherche, et reviennent à sa réactivation. */
    private function syncProducts(Shop $shop): void
    {
        $shop->products()->with(['shop', 'category', 'variants'])->each(fn ($product) => $product->syncSearchIndex());
    }
}
