<?php

namespace Database\Factories;

use App\Enums\ShopStatus;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

/**
 * @extends Factory<Shop>
 */
class ShopFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->seller(),
            'name' => $name = fake()->unique()->company(),
            'slug' => Str::slug($name).'-'.Str::lower(Str::random(4)),
            'phone' => '+2459'.fake()->numerify('########'),
            'neighborhood' => fake()->randomElement(['Bandim', 'Pluba', 'Bairro Militar', 'Santa Luzia']),
            'status' => ShopStatus::Pending,
        ];
    }

    public function verified(): static
    {
        return $this->state([
            'status' => ShopStatus::Verified,
            'verified_at' => now(),
        ]);
    }
}
