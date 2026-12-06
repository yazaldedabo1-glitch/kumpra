<?php

namespace App\Services;

use App\Contracts\OrangeMoneyGateway;
use App\Enums\OrderStatus;
use App\Enums\PaymentMethod;
use App\Enums\PaymentStatus;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Throwable;

/**
 * Paiement Orange Money d'une commande :
 * 1. start() crée la demande chez Orange et renvoie l'adresse de la page de paiement ;
 * 2. Orange prévient notif_url, et l'app peut aussi demander refresh() au retour du client ;
 * 3. dans les deux cas le statut est relu chez Orange avant de marquer payé ou échoué.
 * Sans paiement au bout de N minutes, la commande est annulée et le stock rendu.
 */
class PaymentService
{
    public function __construct(private OrangeMoneyGateway $gateway, private CheckoutService $checkout) {}

    /** Crée la demande de paiement ; en cas d'échec chez Orange la commande reste en attente, l'app peut réessayer. */
    public function start(Order $order): ?Payment
    {
        $payment = $this->pendingPayment($order);
        if (! $payment) {
            return null;
        }
        if ($payment->provider_reference) {
            return $payment; // déjà créé (nouvel essai réseau)
        }

        try {
            $session = $this->gateway->initiate(
                $order,
                $payment,
                route('payments.orange-money.notify'),
                config('kumpra.payments.return_url') ?: url('/'),
            );
        } catch (Throwable $e) {
            Log::error('Orange Money : demande de paiement refusée', ['order' => $order->reference, 'error' => $e->getMessage()]);

            return $payment;
        }

        $payment->update([
            'provider_reference' => $session->payToken,
            'provider_payload' => ['payment_url' => $session->paymentUrl, 'notif_token' => $session->notifToken],
        ]);

        return $payment;
    }

    /** Retour du client dans l'app : relit le statut, ou recrée la demande si Orange avait refusé de la créer. */
    public function sync(Order $order): void
    {
        $payment = $this->pendingPayment($order);
        if (! $payment) {
            return;
        }
        $payment->provider_reference ? $this->refresh($payment) : $this->start($order);
    }

    /** Notification serveur à serveur d'Orange : { status, notif_token, txnid }. */
    public function handleNotification(array $data): ?Payment
    {
        $token = (string) ($data['notif_token'] ?? '');
        if ($token === '') {
            return null;
        }

        $payment = Payment::where('method', PaymentMethod::OrangeMoney)
            ->where('status', PaymentStatus::Pending)
            ->whereNotNull('provider_reference')
            ->get()
            ->first(fn (Payment $p) => hash_equals((string) ($p->provider_payload['notif_token'] ?? ''), $token));

        if (! $payment) {
            return null;
        }

        return $this->refresh($payment, $data['txnid'] ?? null);
    }

    /** Relit le statut chez Orange et applique le résultat. */
    public function refresh(Payment $payment, ?string $txnId = null): Payment
    {
        if ($payment->status !== PaymentStatus::Pending || ! $payment->provider_reference) {
            return $payment;
        }

        try {
            $status = $this->gateway->status($payment->order, $payment);
        } catch (Throwable $e) {
            Log::warning('Orange Money : statut illisible', ['payment' => $payment->id, 'error' => $e->getMessage()]);

            return $payment;
        }

        return match ($status) {
            'SUCCESS' => $this->markPaid($payment, $txnId),
            'FAILED', 'EXPIRED' => $this->markFailed($payment, strtolower($status)),
            default => $payment,
        };
    }

    /** Commandes Orange Money restées impayées trop longtemps : dernière lecture chez Orange, puis annulation. */
    public function expireStale(): int
    {
        $count = 0;
        Payment::with('order')
            ->where('method', PaymentMethod::OrangeMoney)
            ->where('status', PaymentStatus::Pending)
            ->where('created_at', '<', now()->subMinutes(config('kumpra.payments.expire_minutes')))
            ->each(function (Payment $payment) use (&$count) {
                $payment = $this->refresh($payment);
                if ($payment->status === PaymentStatus::Pending) {
                    $this->markFailed($payment, 'expired');
                }
                $count += $payment->fresh()->status === PaymentStatus::Failed ? 1 : 0;
            });

        return $count;
    }

    private function markPaid(Payment $payment, ?string $txnId): Payment
    {
        $paid = DB::transaction(function () use ($payment, $txnId) {
            $locked = Payment::whereKey($payment->id)->lockForUpdate()->first();
            if ($locked->status !== PaymentStatus::Pending) {
                return false; // notification et retour de l'app en même temps
            }
            $locked->update([
                'status' => PaymentStatus::Paid,
                'paid_at' => now(),
                'provider_payload' => array_merge($locked->provider_payload ?? [], array_filter(['txnid' => $txnId])),
            ]);

            return true;
        });

        if ($paid) {
            // les vendeurs ne sont prévenus qu'une fois l'argent reçu
            $this->checkout->notifyPlaced($payment->order->fresh());
        }

        return $payment->fresh();
    }

    private function markFailed(Payment $payment, string $reason): Payment
    {
        DB::transaction(function () use ($payment, $reason) {
            $locked = Payment::whereKey($payment->id)->lockForUpdate()->first();
            if ($locked->status !== PaymentStatus::Pending) {
                return;
            }
            $locked->update(['status' => PaymentStatus::Failed, 'provider_payload' => array_merge($locked->provider_payload ?? [], ['failure' => $reason])]);

            $order = $locked->order;
            if ($order->status === OrderStatus::Pending || $order->status === OrderStatus::Confirmed) {
                $this->checkout->cancel($order->load('items'), 'payment_'.$reason);
            }
        });

        return $payment->fresh();
    }

    private function pendingPayment(Order $order): ?Payment
    {
        if ($order->payment_method !== PaymentMethod::OrangeMoney) {
            return null;
        }

        return $order->payments()->where('method', PaymentMethod::OrangeMoney)->where('status', PaymentStatus::Pending)->latest('id')->first();
    }
}
