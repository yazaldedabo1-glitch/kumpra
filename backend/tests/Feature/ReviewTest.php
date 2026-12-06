<?php

namespace Tests\Feature;

use App\Enums\OrderStatus;
use App\Enums\ProductStatus;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReviewTest extends TestCase
{
    use RefreshDatabase;

    private User $customer;

    private Product $product;

    protected function setUp(): void
    {
        parent::setUp();
        $this->customer = User::factory()->create(['name' => 'Aissatu Baldé']);
        $this->product = Product::factory()->create(['status' => ProductStatus::Active, 'slug' => 'creme-karite']);
    }

    private function item(OrderStatus $status = OrderStatus::Delivered, ?User $customer = null): OrderItem
    {
        $variant = ProductVariant::factory()->for($this->product)->create(['price' => 4500]);
        $order = Order::factory()->create(['user_id' => ($customer ?? $this->customer)->id, 'status' => $status]);

        return OrderItem::create([
            'order_id' => $order->id,
            'shop_id' => $this->product->shop_id,
            'product_variant_id' => $variant->id,
            'product_name' => $this->product->name,
            'variant_attributes' => [],
            'unit_price' => 4500,
            'quantity' => 1,
            'line_total' => 4500,
            'commission_amount' => 450,
            'status' => $status === OrderStatus::Delivered ? 'delivered' : 'pending',
        ]);
    }

    public function test_customer_reviews_a_delivered_item_once(): void
    {
        $item = $this->item();
        Sanctum::actingAs($this->customer);

        $this->postJson('/api/v1/reviews', ['order_item_id' => $item->id, 'rating' => 5, 'comment' => '  Muito bom!  '])
            ->assertCreated()
            ->assertJsonPath('data.rating', 5)
            ->assertJsonPath('data.comment', 'Muito bom!')
            ->assertJsonPath('data.author', 'Aissatu B.')
            ->assertJsonPath('data.verified_purchase', true);

        $this->postJson('/api/v1/reviews', ['order_item_id' => $item->id, 'rating' => 1])->assertJsonValidationErrors('order_item_id');

        // la commande indique la note donnée
        $this->getJson("/api/v1/orders/{$item->order->reference}")->assertJsonPath('data.shops.0.items.0.review_rating', 5);
    }

    public function test_cannot_review_before_delivery_or_someone_elses_order(): void
    {
        Sanctum::actingAs($this->customer);
        $this->postJson('/api/v1/reviews', ['order_item_id' => $this->item(OrderStatus::OutForDelivery)->id, 'rating' => 4])
            ->assertJsonValidationErrors('order_item_id');
        $this->postJson('/api/v1/reviews', ['order_item_id' => $this->item(customer: User::factory()->create())->id, 'rating' => 4])
            ->assertNotFound();
        $this->postJson('/api/v1/reviews', ['order_item_id' => $this->item()->id, 'rating' => 6])->assertJsonValidationErrors('rating');
    }

    public function test_rating_shown_on_product_and_shop_and_hidden_reviews_excluded(): void
    {
        Sanctum::actingAs($this->customer);
        $this->postJson('/api/v1/reviews', ['order_item_id' => $this->item()->id, 'rating' => 5])->assertCreated();
        $low = $this->postJson('/api/v1/reviews', ['order_item_id' => $this->item()->id, 'rating' => 2, 'comment' => 'insulte'])->json('data.id');

        $this->getJson('/api/v1/products/creme-karite')->assertJsonPath('data.rating', ['average' => 3.5, 'count' => 2]);

        // l'admin masque l'avis injurieux
        Sanctum::actingAs(User::factory()->admin()->create());
        $this->getJson('/api/v1/admin/reviews?max_rating=2')->assertJsonCount(1, 'data')->assertJsonPath('data.0.author.name', 'Aissatu Baldé');
        $this->postJson("/api/v1/admin/reviews/{$low}/hide")->assertOk()->assertJsonPath('data.status', 'hidden');

        $this->getJson('/api/v1/products/creme-karite')->assertJsonPath('data.rating', ['average' => 5, 'count' => 1]);
        $this->getJson('/api/v1/products/creme-karite/reviews')->assertJsonCount(1, 'data')->assertJsonMissingPath('data.0.status');
        $this->getJson('/api/v1/products?per_page=5')->assertJsonPath('data.0.rating.count', 1);
        $this->getJson("/api/v1/shops/{$this->product->shop->slug}")->assertJsonPath('data.rating', ['average' => 5, 'count' => 1]);
    }

    public function test_only_admins_moderate(): void
    {
        Sanctum::actingAs($this->customer);
        $this->getJson('/api/v1/admin/reviews')->assertForbidden();
    }
}
