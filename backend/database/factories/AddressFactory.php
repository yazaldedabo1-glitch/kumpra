<?php

namespace Database\Factories;

use App\Models\Address;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Address>
 */
class AddressFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'label' => 'Casa',
            'city' => 'Bissau',
            'neighborhood' => fake()->randomElement(['Bandim', 'Pluba', 'Bairro Militar', 'Santa Luzia']),
            'landmark' => 'Perto da farmácia, portão azul',
            'latitude' => fake()->latitude(11.83, 11.90),
            'longitude' => fake()->longitude(-15.65, -15.55),
            'phone' => '+2459'.fake()->numerify('########'),
            'is_default' => true,
        ];
    }
}
