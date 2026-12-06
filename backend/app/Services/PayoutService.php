<?php

namespace App\Services;

use App\Enums\DeliveryStatus;
use App\Enums\OrderItemStatus;
use App\Enums\PaymentMethod;
use App\Enums\PayoutStatus;
use App\Models\OrderItem;
use App\Models\Payout;
use App\Models\Shop;
use App\Services\Notifications\Notifier;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Reversements aux vendeurs : Kumpra encaisse (cash du livreur ou Orange Money), garde sa commission
 * et reverse le reste à chaque boutique.
 *
 * Un article est « dû » au vendeur quand il est livré, pas encore reversé, et que l'argent est
 * réellement chez Kumpra : cash remis par le livreur (rapproché par l'admin) ou paiement Orange Money.
 */
class PayoutService
{
    public function __construct(private Notifier $notifier) {}

    /** Articles dont l'argent est chez Kumpra et pas encore reversé. */
    public function dueItems(): Builder
    {
        return OrderItem::query()
            ->where('order_items.status', OrderItemStatus::Delivered)
            ->whereNull('order_items.payout_id')
            ->whereHas('order', fn ($order) => $order->where(fn ($paid) => $paid
                ->where('payment_method', PaymentMethod::OrangeMoney)
                ->orWhereHas('deliveries', fn ($d) => $d->where('status', DeliveryStatus::Delivered)->whereNotNull('cash_reconciled_at'))));
    }

    /** Livrés, mais le cash est encore chez le livreur : sera dû après le rapprochement. */
    public function awaitingCashItems(): Builder
    {
        return OrderItem::query()
            ->where('order_items.status', OrderItemStatus::Delivered)
            ->whereNull('order_items.payout_id')
            ->whereHas('order', fn ($order) => $order
                ->where('payment_method', PaymentMethod::CashOnDelivery)
                ->whereDoesntHave('deliveries', fn ($d) => $d->where('status', DeliveryStatus::Delivered)->whereNotNull('cash_reconciled_at')));
    }

    /** Solde par boutique : brut, commission, net à reverser, et ce qui attend encore le cash. */
    public function balances(?int $shopId = null): Collection
    {
        $sum = fn (Builder $q) => $q->when($shopId, fn ($q) => $q->where('shop_id', $shopId))
            ->groupBy('shop_id')
            ->selectRaw('shop_id, COUNT(*) as items, SUM(line_total) as gross, SUM(commission_amount) as commission')
            ->get()->keyBy('shop_id');

        $due = $sum($this->dueItems());
        $waiting = $sum($this->awaitingCashItems());
        $shops = Shop::whereIn('id', $due->keys()->merge($waiting->keys())->unique())->get()->keyBy('id');

        return $shops->map(function (Shop $shop) use ($due, $waiting) {
            $d = $due[$shop->id] ?? null;
            $w = $waiting[$shop->id] ?? null;

            return [
                'shop' => ['id' => $shop->id, 'name' => $shop->name, 'phone' => $shop->phone, 'whatsapp' => $shop->whatsapp],
                'items' => (int) ($d->items ?? 0),
                'gross' => (int) ($d->gross ?? 0),
                'commission' => (int) ($d->commission ?? 0),
                'net' => (int) (($d->gross ?? 0) - ($d->commission ?? 0)),
                'awaiting_cash' => (int) (($w->gross ?? 0) - ($w->commission ?? 0)),
            ];
        })->sortByDesc('net')->values();
    }

    /** Prépare le reversement de tout ce qui est dû à la boutique (statut « à payer »). */
    public function create(Shop $shop): Payout
    {
        return DB::transaction(function () use ($shop) {
            $items = $this->dueItems()->where('shop_id', $shop->id)->with('order.deliveries')->lockForUpdate()->get();
            if ($items->isEmpty()) {
                throw ValidationException::withMessages(['shop_id' => __('payouts.nothing_due')]);
            }

            $dates = $items->map(fn (OrderItem $i) => $i->order->deliveries->where('status', DeliveryStatus::Delivered)->max('delivered_at') ?? $i->updated_at)->filter();
            $gross = (int) $items->sum('line_total');
            $commission = (int) $items->sum('commission_amount');

            $payout = $shop->payouts()->create([
                'period_start' => $dates->min(),
                'period_end' => $dates->max(),
                'gross_amount' => $gross,
                'commission_amount' => $commission,
                'net_amount' => $gross - $commission,
                'status' => PayoutStatus::Pending,
            ]);
            OrderItem::whereIn('id', $items->pluck('id'))->update(['payout_id' => $payout->id]);

            return $payout;
        });
    }

    /** L'admin a remis l'argent au vendeur : le vendeur reçoit un message. */
    public function markPaid(Payout $payout, string $method, ?string $reference): Payout
    {
        if ($payout->status === PayoutStatus::Paid) {
            throw ValidationException::withMessages(['payout' => __('payouts.already_paid')]);
        }
        $payout->update(['status' => PayoutStatus::Paid, 'method' => $method, 'reference' => $reference, 'paid_at' => now()]);

        $shop = $payout->shop;
        $this->notifier->send($shop->phone, $shop->owner?->locale, 'payouts.sms_paid', [
            'amount' => number_format($payout->net_amount, 0, ',', ' '),
            'shop' => $shop->name,
        ]);

        return $payout;
    }

    /** Annule un reversement pas encore payé : ses articles redeviennent dus. */
    public function cancel(Payout $payout): void
    {
        if ($payout->status === PayoutStatus::Paid) {
            throw ValidationException::withMessages(['payout' => __('payouts.already_paid')]);
        }
        DB::transaction(function () use ($payout) {
            $payout->orderItems()->update(['payout_id' => null]);
            $payout->delete();
        });
    }
}
