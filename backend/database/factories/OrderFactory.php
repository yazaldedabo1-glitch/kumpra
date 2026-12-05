<?php

namespace Database\Factories;

use App\Enums\OrderStatus;
use App\Enums\PaymentMethod;
use App\Models\Order;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

/**
 * @extends Factory<Order>
 */
class OrderFactory extends Factory
{
    public function definition(): array
    {
        return [
            'reference' => 'KP-'.Str::upper(Str::random(8)),
            'user_id' => User::factory(),
            'delivery_neighborhood' => 'Bandim',
            'delivery_landmark' => 'Perto do mercado',
            'delivery_latitude' => 11.8636,
            'delivery_longitude' => -15.5977,
            'delivery_phone' => '+2459'.fake()->numerify('########'),
            'status' => OrderStatus::Pending,
            'payment_method' => PaymentMethod::CashOnDelivery,
            'subtotal' => 0,
            'delivery_fee' => 1000,
            'total' => 1000,
        ];
    }
}
