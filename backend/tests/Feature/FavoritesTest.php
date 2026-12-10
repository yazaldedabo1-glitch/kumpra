<?php

namespace Tests\Feature;

use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FavoritesTest extends TestCase
{
    use RefreshDatabase;

    private function product(int $stock = 5, array $attributes = []): Product
    {
        $product = Product::factory()->for(Shop::factory()->verified()->create())->create($attributes);
        ProductVariant::factory()->for($product)->create(['stock' => $stock]);

        return $product;
    }

    public function test_customer_saves_lists_and_removes_favorites_with_live_stock(): void
    {
        $user = User::factory()->create();
        $first = $this->product(3);
        $second = $this->product(0);
        Sanctum::actingAs($user);

        $this->postJson('/api/v1/favorites', ['product_id' => $first->id])->assertNoContent();
        $this->postJson('/api/v1/favorites', ['product_id' => $first->id])->assertNoContent(); // rejoué : pas de doublon
        $this->postJson('/api/v1/favorites', ['product_id' => $second->id])->assertNoContent();

        $this->getJson('/api/v1/favorites')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.1.id', $first->id)
            ->assertJsonPath('data.1.variants.0.stock', 3)
            ->assertJsonPath('data.0.in_stock', false);

        $first->variants()->first()->update(['stock' => 1]);
        $this->getJson('/api/v1/favorites')->assertJsonPath('data.1.variants.0.stock', 1);

        $this->deleteJson("/api/v1/favorites/{$first->id}")->assertNoContent();
        $this->deleteJson("/api/v1/favorites/{$first->id}")->assertNoContent();
        $this->getJson('/api/v1/favorites')->assertJsonCount(1, 'data');
    }

    public function test_hidden_products_cannot_be_added_and_disappear_from_the_list(): void
    {
        $user = User::factory()->create();
        $draft = $this->product(5, ['status' => 'draft']);
        $later = $this->product();
        Sanctum::actingAs($user);

        $this->postJson('/api/v1/favorites', ['product_id' => $draft->id])->assertNotFound();
        $this->postJson('/api/v1/favorites', ['product_id' => $later->id])->assertNoContent();
        $later->shop->update(['status' => 'suspended']);
        $this->getJson('/api/v1/favorites')->assertJsonCount(0, 'data');
    }

    public function test_favorites_are_private(): void
    {
        $this->getJson('/api/v1/favorites')->assertUnauthorized();

        $product = $this->product();
        User::factory()->create()->favoriteProducts()->attach($product);
        Sanctum::actingAs(User::factory()->create());
        $this->getJson('/api/v1/favorites')->assertJsonCount(0, 'data');
    }
}
