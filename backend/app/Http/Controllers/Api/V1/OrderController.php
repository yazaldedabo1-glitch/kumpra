<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\PaymentMethod;
use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use App\Services\CheckoutService;
use App\Services\PaymentService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

/** Commandes du client : passer commande depuis le panier, suivre, annuler. */
class OrderController extends Controller
{
    private const RELATIONS = ['items.shop', 'items.review', 'items.variant.product', 'deliveries.courier', 'payments'];

    public function __construct(private CheckoutService $checkout, private PaymentService $payments) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        return OrderResource::collection($request->user()->orders()->with(self::RELATIONS)->latest('id')->paginate(20));
    }

    public function show(Request $request, Order $order): OrderResource
    {
        $this->authorizeOrder($request, $order);

        // retour du client après la page Orange Money : on relit le statut sans attendre la notification
        $this->payments->sync($order);

        return new OrderResource($order->load(self::RELATIONS));
    }

    /** En-tête facultatif « Idempotency-Key » : renvoyer la même requête ne crée pas de doublon. */
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'address_id' => ['required', 'integer', Rule::exists('addresses', 'id')->where('user_id', $request->user()->id)->whereNull('deleted_at')],
            'payment_method' => ['required', Rule::in(config('kumpra.orders.payment_methods'))],
            'notes' => ['nullable', 'string', 'max:500'],
        ]);

        $order = $this->checkout->placeOrder(
            $request->user(),
            $request->user()->addresses()->findOrFail($data['address_id']),
            PaymentMethod::from($data['payment_method']),
            $data['notes'] ?? null,
            CheckoutService::idempotencyKeyFrom($request->header('Idempotency-Key')),
        );
        $this->payments->start($order);
        $orangeMoney = $order->payment_method === PaymentMethod::OrangeMoney;

        return (new OrderResource($order->load(self::RELATIONS)))
            ->additional(['message' => __($orangeMoney ? 'orders.placed_orange_money' : 'orders.placed')])
            ->response()
            ->setStatusCode($order->wasRecentlyCreated ? 201 : 200);
    }

    public function cancel(Request $request, Order $order): OrderResource
    {
        $this->authorizeOrder($request, $order);
        $data = $request->validate(['reason' => ['nullable', 'string', 'max:255']]);

        return new OrderResource($this->checkout->cancel($order, $data['reason'] ?? 'customer')->load(self::RELATIONS));
    }

    private function authorizeOrder(Request $request, Order $order): void
    {
        abort_unless($order->user_id === $request->user()->id, 404);
    }
}
