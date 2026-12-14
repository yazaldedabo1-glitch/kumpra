<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\DeliveryStatus;
use App\Enums\OrderStatus;
use App\Enums\UserRole;
use App\Http\Controllers\Controller;
use App\Http\Resources\DeliveryResource;
use App\Http\Resources\OrderResource;
use App\Http\Resources\UserResource;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\User;
use App\Services\CheckoutService;
use App\Services\DeliveryService;
use App\Support\PhoneNumber;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

/** Dashboard admin : commandes, affectation des livreurs, rapprochement du cash. */
class OrderController extends Controller
{
    private const RELATIONS = ['items.shop', 'deliveries.courier', 'customer'];

    public function __construct(private DeliveryService $deliveries, private CheckoutService $checkout) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['status' => ['nullable', Rule::enum(OrderStatus::class)]]);

        return OrderResource::collection(
            Order::with(self::RELATIONS)
                ->when($request->status, fn ($q, $status) => $q->where('status', $status))
                ->latest('id')
                ->paginate(20)
        );
    }

    public function show(Order $order): OrderResource
    {
        return new OrderResource($order->load(self::RELATIONS));
    }

    public function assign(Request $request, Order $order): DeliveryResource
    {
        $data = $request->validate(['courier_id' => ['required', 'integer', 'exists:users,id']]);

        $delivery = $this->deliveries->assign($order, User::findOrFail($data['courier_id']));

        return new DeliveryResource($delivery->fresh(['order.customer', 'order.items.shop', 'courier']));
    }

    /** L'équipe donne une nouvelle estimation au client (ex. retard, pluie) : « dans 30 à 60 min ». */
    public function eta(Request $request, Order $order): OrderResource
    {
        $data = $request->validate([
            'min_minutes' => ['required', 'integer', 'min:5', 'max:2880'],
            'max_minutes' => ['required', 'integer', 'min:5', 'max:2880', 'gte:min_minutes'],
        ]);
        abort_if(in_array($order->status, [OrderStatus::Delivered, OrderStatus::Cancelled, OrderStatus::Returned], true), 422, __('orders.eta_closed'));
        $order->update(['eta_from' => now()->addMinutes($data['min_minutes']), 'eta_to' => now()->addMinutes($data['max_minutes'])]);

        return $this->show($order);
    }

    public function cancel(Request $request, Order $order): OrderResource
    {
        $data = $request->validate(['reason' => ['required', 'string', 'max:255']]);

        return new OrderResource($this->checkout->cancel($order, $data['reason'], byAdmin: true)->load(self::RELATIONS));
    }

    /** Livreurs actifs avec le cash qu'ils détiennent encore. */
    /** Crée un livreur (ou promeut un compte existant) ; il se connecte avec son numéro et le code reçu. */
    public function storeCourier(Request $request): JsonResponse
    {
        $data = $request->validate(['phone' => ['required', 'string', 'max:30'], 'name' => ['required', 'string', 'max:255']]);
        $phone = PhoneNumber::normalize($data['phone']) ?? throw ValidationException::withMessages(['phone' => __('auth.phone_invalid')]);

        $user = User::firstOrNew(['phone' => $phone]);
        abort_if($user->exists && $user->role === UserRole::Admin, 409);
        $user->fill(['name' => $data['name'], 'role' => UserRole::Courier, 'is_active' => true])->save();

        return (new UserResource($user->fresh()))->response()->setStatusCode($user->wasRecentlyCreated ? 201 : 200);
    }

    /** Courses livrées dont le cash n'a pas encore été remis (avec écart éventuel). */
    public function pendingCash(Request $request): AnonymousResourceCollection
    {
        $request->validate(['courier_id' => ['nullable', 'integer']]);

        return DeliveryResource::collection(
            Delivery::with(['order.customer', 'order.items.shop', 'courier'])
                ->where('status', DeliveryStatus::Delivered)
                ->whereNull('cash_reconciled_at')
                ->when($request->courier_id, fn ($q, $id) => $q->where('courier_id', $id))
                ->oldest('delivered_at')
                ->paginate(50)
        );
    }

    public function reconcile(Delivery $delivery): DeliveryResource
    {
        return new DeliveryResource($this->deliveries->reconcile($delivery)->fresh(['order.customer', 'order.items.shop', 'courier']));
    }
}
