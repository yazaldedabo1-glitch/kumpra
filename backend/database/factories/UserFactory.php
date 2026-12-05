<?php

namespace Database\Factories;

use App\Enums\UserRole;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/**
 * @extends Factory<User>
 */
class UserFactory extends Factory
{
    /**
     * The current password being used by the factory.
     */
    protected static ?string $password;

    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'phone' => '+2459'.fake()->unique()->numerify('########'),
            'phone_verified_at' => now(),
            'name' => fake()->name(),
            'email' => null,
            'password' => null,
            'role' => UserRole::Customer,
            'locale' => 'pt',
            'is_active' => true,
            'remember_token' => Str::random(10),
        ];
    }

    /**
     * Numéro de téléphone non encore vérifié par code SMS.
     */
    public function unverified(): static
    {
        return $this->state(fn (array $attributes) => [
            'phone_verified_at' => null,
        ]);
    }

    public function seller(): static
    {
        return $this->state(['role' => UserRole::Seller]);
    }

    public function courier(): static
    {
        return $this->state(['role' => UserRole::Courier]);
    }

    public function admin(): static
    {
        return $this->state([
            'role' => UserRole::Admin,
            'email' => fake()->unique()->safeEmail(),
            'password' => static::$password ??= Hash::make('password'),
        ]);
    }
}
