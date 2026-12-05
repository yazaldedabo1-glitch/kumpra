<?php

namespace App\Http\Controllers\Api\V1\Courier;

use App\Enums\DeliveryStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\DeliveryResource;
use App\Models\Delivery;
use App\Services\DeliveryService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/** App livreur : courses assignées, récupération, livraison et cash encaissé. */
class DeliveryController extends Controller
{
    private const RELATIONS = ['order.customer', 'order.items.shop', 'courier'];

    public function __construct(private DeliveryService $deliveries) {}

    /** Courses en cours par défaut ; ?history=1 pour les courses terminées. */
    public function index(Request $request): AnonymousResourceCollection
    {
        $active = [DeliveryStatus::Assigned, DeliveryStatus::PickedUp];

        $deliveries = $request->user()->deliveries()
            ->with(self::RELATIONS)
            ->when($request->boolean('history'), fn ($q) => $q->whereNotIn('status', $active), fn ($q) => $q->whereIn('status', $active))
            ->latest('assigned_at')
            ->paginate(20);

        return DeliveryResource::collection($deliveries);
    }

    /** Cash encaissé et pas encore remis à Kumpra. */
    public function cash(Request $request): array
    {
        $pending = $request->user()->deliveries()
            ->where('status', DeliveryStatus::Delivered)
            ->whereNull('cash_reconciled_at');

        return ['cash_in_hand' => (int) $pending->sum('cash_collected'), 'deliveries' => $pending->count(), 'currency' => 'XOF'];
    }

    public function show(Request $request, Delivery $delivery): DeliveryResource
    {
        $this->authorizeDelivery($request, $delivery);

        return new DeliveryResource($delivery->load(self::RELATIONS));
    }

    public function pickUp(Request $request, Delivery $delivery): DeliveryResource
    {
        $this->authorizeDelivery($request, $delivery);

        return new DeliveryResource($this->deliveries->pickUp($delivery->load(self::RELATIONS))->fresh(self::RELATIONS));
    }

    public function deliver(Request $request, Delivery $delivery): DeliveryResource
    {
        $this->authorizeDelivery($request, $delivery);
        $data = $request->validate(['cash_collected' => ['required', 'integer', 'min:0']]);

        return new DeliveryResource($this->deliveries->deliver($delivery->load(self::RELATIONS), $data['cash_collected'])->fresh(self::RELATIONS));
    }

    public function fail(Request $request, Delivery $delivery): DeliveryResource
    {
        $this->authorizeDelivery($request, $delivery);
        $data = $request->validate(['reason' => ['required', 'string', 'max:255']]);

        return new DeliveryResource($this->deliveries->fail($delivery->load(self::RELATIONS), $data['reason'])->fresh(self::RELATIONS));
    }

    private function authorizeDelivery(Request $request, Delivery $delivery): void
    {
        abort_unless($delivery->courier_id === $request->user()->id, 404);
    }
}
