<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\ProductEvent;
use App\Models\ProductVariant;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class RecommendationsTest extends TestCase
{
    use RefreshDatabase;

    private const VISITOR = '6f1c2a9e-0b7d-4a51-9c3e-2d8f4b6a1e90';

    private function product(array $attributes = [], int $price = 5000, int $stock = 5, ?Shop $shop = null): Product
    {
        $product = Product::factory()->for($shop ?? Shop::factory()->verified()->create())->create($attributes);
        ProductVariant::factory()->for($product)->create(['price' => $price, 'stock' => $stock]);

        return $product;
    }

    private function viewed(string $visitor, Product ...$products): void
    {
        $this->withHeader('X-Visitor-Id', $visitor)
            ->postJson('/api/v1/events', ['events' => array_map(fn ($p) => ['type' => 'view', 'product_id' => $p->id], $products)])
            ->assertNoContent();
    }

    public function test_anonymous_visitor_events_are_recorded_and_invalid_ones_ignored(): void
    {
        $product = $this->product();

        $this->withHeader('X-Visitor-Id', self::VISITOR)->postJson('/api/v1/events', ['events' => [
            ['type' => 'view', 'product_id' => $product->id],
            ['type' => 'cart', 'product_id' => $product->id, 'at' => now()->subHour()->toIso8601String()],
            ['type' => 'search', 'query' => '  Capa iPhone '],
            ['type' => 'view', 'product_id' => 999999], // produit inconnu
            ['type' => 'search', 'query' => 'a'], // trop court
        ]])->assertNoContent();

        $this->assertSame(3, ProductEvent::where('visitor_id', self::VISITOR)->count());
        $this->assertSame('capa iphone', ProductEvent::where('type', 'search')->value('query'));

        // sans compte ni identifiant de visiteur (cookies refusés) : rien n'est gardé
        $this->flushHeaders()->postJson('/api/v1/events', ['events' => [['type' => 'view', 'product_id' => $product->id]]])->assertNoContent();
        $this->assertSame(3, ProductEvent::count());

        $this->postJson('/api/v1/events', ['events' => [['type' => 'like', 'product_id' => $product->id]]])->assertUnprocessable();
    }

    public function test_training_learns_products_viewed_by_the_same_customers(): void
    {
        $phone = $this->product(['name' => 'Telefone']);
        $case = $this->product(['name' => 'Capa']);
        $dress = $this->product(['name' => 'Vestido']);

        // trois visiteurs regardent le téléphone et la coque, un seul la robe
        foreach (['aaaaaaaaaaaaaaaa1', 'aaaaaaaaaaaaaaaa2', 'aaaaaaaaaaaaaaaa3'] as $visitor) {
            $this->viewed($visitor, $phone, $case);
        }
        $this->viewed('aaaaaaaaaaaaaaaa4', $phone, $dress);

        $this->artisan('kumpra:train-recommendations')->assertSuccessful();

        $this->getJson("/api/v1/products/{$phone->slug}/similar")
            ->assertOk()
            ->assertJsonPath('data.0.id', $case->id)
            ->assertJsonPath('data.1.id', $dress->id);
    }

    public function test_similar_products_fall_back_to_the_same_category_at_a_close_price(): void
    {
        $category = Category::factory()->create();
        $product = $this->product(['category_id' => $category->id], 10000);
        $close = $this->product(['category_id' => $category->id], 11000);
        $far = $this->product(['category_id' => $category->id], 90000);
        $this->product(['category_id' => $category->id], 10000, stock: 0); // épuisé
        $this->product([], 10000); // autre rayon

        $this->getJson("/api/v1/products/{$product->slug}/similar")
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $close->id)
            ->assertJsonPath('data.1.id', $far->id);
    }

    public function test_for_you_follows_the_customer_habits_and_skips_what_they_bought(): void
    {
        $phones = Category::factory()->create();
        $fashion = Category::factory()->create();
        $viewed = $this->product(['category_id' => $phones->id]);
        $sameAisle = $this->product(['category_id' => $phones->id]);
        $bought = $this->product(['category_id' => $phones->id]);
        $other = $this->product(['category_id' => $fashion->id]);

        $user = User::factory()->create();
        $order = Order::factory()->create(['user_id' => $user->id, 'status' => 'delivered']);
        $variant = $bought->variants()->first();
        OrderItem::create(['order_id' => $order->id, 'shop_id' => $bought->shop_id, 'product_variant_id' => $variant->id, 'product_name' => $bought->name, 'unit_price' => 5000, 'quantity' => 1, 'line_total' => 5000, 'status' => 'delivered']);

        // vu sans compte, puis connecté sur le même téléphone : l'historique rejoint le compte
        $this->viewed(self::VISITOR, $viewed, $viewed);
        Sanctum::actingAs($user);
        $ids = collect($this->withHeader('X-Visitor-Id', self::VISITOR)->getJson('/api/v1/recommendations')->assertOk()->json('data'))->pluck('id');

        $this->assertSame($user->id, ProductEvent::where('visitor_id', self::VISITOR)->value('user_id'));
        $this->assertSame($sameAisle->id, $ids->first(), 'le rayon qu\'il regarde passe avant les autres');
        $this->assertNotContains($bought->id, $ids);
        $this->assertContains($other->id, $ids, 'complété avec les produits populaires');
        $this->assertTrue($ids->search($viewed->id) > $ids->search($sameAisle->id), 'déjà vu : après les découvertes');
    }

    public function test_searches_bring_matching_products(): void
    {
        $this->product(['name' => 'Panela de pressão']);
        $match = $this->product(['name' => 'Creme hidratante karité']);

        $this->withHeader('X-Visitor-Id', self::VISITOR)
            ->postJson('/api/v1/events', ['events' => [['type' => 'search', 'query' => 'karité']]])->assertNoContent();

        $this->withHeader('X-Visitor-Id', self::VISITOR)->getJson('/api/v1/recommendations')
            ->assertOk()->assertJsonPath('data.0.id', $match->id);
    }

    public function test_new_visitor_gets_popular_products_with_few_per_shop(): void
    {
        $shop = Shop::factory()->verified()->create();
        $products = collect(range(1, 5))->map(fn () => $this->product(shop: $shop));
        $elsewhere = $this->product();
        $this->product(['status' => 'draft']);

        $ids = collect($this->flushHeaders()->getJson('/api/v1/recommendations?limit=4')->assertOk()->assertJsonCount(4, 'data')->json('data'))->pluck('id');
        $this->assertContains($elsewhere->id, $ids, 'pas plus de 3 produits de la même boutique tant qu\'il y a le choix');

        // pas assez d'autres boutiques : la liste est complétée plutôt que raccourcie
        $this->getJson('/api/v1/recommendations?limit=10')->assertJsonCount(1 + $products->count(), 'data');
    }

    public function test_history_can_be_erased_and_is_pruned_after_the_retention_period(): void
    {
        $product = $this->product();
        $user = User::factory()->create();
        $this->viewed(self::VISITOR, $product);
        ProductEvent::create(['user_id' => $user->id, 'type' => 'view', 'product_id' => $product->id, 'created_at' => now()->subDays(200)]);

        $this->artisan('kumpra:prune-events')->assertSuccessful();
        $this->assertSame(0, ProductEvent::where('user_id', $user->id)->count());

        $this->withHeader('X-Visitor-Id', self::VISITOR)->deleteJson('/api/v1/events')->assertNoContent();
        $this->assertSame(0, ProductEvent::count());
    }

    public function test_personalized_off_returns_the_same_list_as_a_new_visitor(): void
    {
        Cache::flush();
        $a = $this->product();
        $this->product();
        $this->viewed(self::VISITOR, $a, $a, $a);
        $generic = $this->flushHeaders()->getJson('/api/v1/recommendations')->json('data.*.id');

        $this->assertCount(2, $generic);

        $this->withHeader('X-Visitor-Id', self::VISITOR)->getJson('/api/v1/recommendations?personalized=0')
            ->assertOk()->assertJsonPath('data.*.id', $generic);
    }
}
