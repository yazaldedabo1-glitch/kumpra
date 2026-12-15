<?php

namespace App\Http\Controllers\Api\V1\Courier;

use App\Enums\DeliveryStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\DeliveryResource;
use App\Models\Delivery;
use App\Services\DeliveryService;
use Carbon\CarbonInterface;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Carbon;

/** App livreur : courses assignées, récupération, livraison et cash encaissé. */
class DeliveryController extends Controller
{
    private const RELATIONS = ['order.customer', 'order.items.shop', 'courier'];

    /** Heure de l'action quand l'app l'a faite hors ligne et l'envoie au retour du réseau (ISO 8601). */
    private const OCCURRED_AT = ['occurred_at' => ['nullable', 'date']];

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

        // bilan du jour (fuseau de l'app : Bissau = UTC)
        $since = now()->startOfDay();
        $deliveredToday = $request->user()->deliveries()->where('status', DeliveryStatus::Delivered)->where('delivered_at', '>=', $since);
        $failedToday = $request->user()->deliveries()->where('status', DeliveryStatus::Failed)->where('updated_at', '>=', $since);

        return [
            'cash_in_hand' => (int) $pending->sum('cash_collected'),
            'deliveries' => $pending->count(),
            'currency' => 'XOF',
            'today' => [
                'delivered' => (clone $deliveredToday)->count(),
                'failed' => $failedToday->count(),
                'cash_collected' => (int) $deliveredToday->sum('cash_collected'),
            ],
        ];
    }

    public function show(Request $request, Delivery $delivery): DeliveryResource
    {
        $this->authorizeDelivery($request, $delivery);

        return new DeliveryResource($delivery->load(self::RELATIONS));
    }

    public function pickUp(Request $request, Delivery $delivery): DeliveryResource
    {
        $this->authorizeDelivery($request, $delivery);

        $data = $request->validate(self::OCCURRED_AT);

        return new DeliveryResource($this->deliveries->pickUp($delivery->load(self::RELATIONS), $this->occurredAt($data))->fresh(self::RELATIONS));
    }

    public function deliver(Request $request, Delivery $delivery): DeliveryResource
    {
        $this->authorizeDelivery($request, $delivery);
        $data = $request->validate([
            'cash_collected' => ['required', 'integer', 'min:0'],
            // code donné par le client à la remise (absent : client sans code)
            'delivery_code' => ['nullable', 'string', 'max:10'],
            ...self::OCCURRED_AT,
        ]);

        return new DeliveryResource($this->deliveries->deliver($delivery->load(self::RELATIONS), $data['cash_collected'], $this->occurredAt($data), $data['delivery_code'] ?? null)->fresh(self::RELATIONS));
    }

    public function fail(Request $request, Delivery $delivery): DeliveryResource
    {
        $this->authorizeDelivery($request, $delivery);
        $data = $request->validate(['reason' => ['required', 'string', 'max:255']]);

        return new DeliveryResource($this->deliveries->fail($delivery->load(self::RELATIONS), $data['reason'])->fresh(self::RELATIONS));
    }

    private function occurredAt(array $data): ?CarbonInterface
    {
        return isset($data['occurred_at']) ? Carbon::parse($data['occurred_at'])->utc() : null;
    }

    private function authorizeDelivery(Request $request, Delivery $delivery): void
    {
        abort_unless($delivery->courier_id === $request->user()->id, 404);
    }
}
