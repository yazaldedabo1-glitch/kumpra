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

    /** Avec un dossier d'identité complet (carte d'identité + selfie), pour pouvoir être validée. */
    public function withIdentity(): static
    {
        return $this->afterCreating(fn (Shop $shop) => $shop->identity()->create([
            'document_type' => 'national_id',
            'front_path' => "identity/{$shop->id}/front.jpg",
            'back_path' => "identity/{$shop->id}/back.jpg",
            'selfie_path' => "identity/{$shop->id}/selfie.mp4",
            'selfie_mime' => 'video/mp4',
            'submitted_at' => now(),
        ]));
    }

    /** Avec le contrat vendeur accepté dans la version en vigueur. */
    public function withContract(): static
    {
        return $this->afterCreating(fn (Shop $shop) => $shop->agreements()->create([
            'user_id' => $shop->user_id,
            'version' => config('kumpra.seller_contract.version'),
            'locale' => 'pt',
            'signer_name' => 'Vendedor Teste',
            'phone' => $shop->owner->phone,
            'body' => '# Contrato',
            'body_sha256' => hash('sha256', '# Contrato'),
            'accepted_at' => now(),
        ]));
    }
}
