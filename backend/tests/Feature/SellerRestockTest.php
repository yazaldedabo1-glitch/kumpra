<?php

namespace Tests\Feature;

use App\Enums\ProductStatus;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SellerRestockTest extends TestCase
{
    use RefreshDatabase;

    private function variant(Shop $shop, int $stock, array $product = []): ProductVariant
    {
        $p = Product::factory()->create(['shop_id' => $shop->id] + $product);

        return ProductVariant::factory()->create(['product_id' => $p->id, 'stock' => $stock]);
    }

    private function sell(ProductVariant $v, int $qty, string $status = 'delivered', ?string $at = null): void
    {
        $order = Order::factory()->create();
        $item = OrderItem::create(['order_id' => $order->id, 'shop_id' => $v->product->shop_id, 'product_variant_id' => $v->id,
            'product_name' => $v->product->name, 'unit_price' => 1000, 'quantity' => $qty, 'line_total' => 1000 * $qty, 'status' => $status]);
        if ($at) {
            $item->forceFill(['created_at' => $at])->save();
        }
    }

    public function test_lists_low_and_out_of_stock_variants_most_urgent_first(): void
    {
        config(['kumpra.orders.low_stock_threshold' => 2]);
        $shop = Shop::factory()->verified()->create();
        $low = $this->variant($shop, 2, ['name' => 'Pouco']);
        $outQuiet = $this->variant($shop, 0, ['name' => 'Esgotado calmo']);
        $outHot = $this->variant($shop, 0, ['name' => 'Esgotado procurado']);
        $this->variant($shop, 10, ['name' => 'Com stock']);
        $this->variant($shop, 0, ['name' => 'Arquivado', 'status' => ProductStatus::Archived]);
        $this->variant(Shop::factory()->verified()->create(), 0, ['name' => 'Outra loja']);
        $this->sell($outHot, 4);
        $this->sell($outHot, 9, 'cancelled');
        $this->sell($outHot, 7, 'delivered', now()->subDays(40)->toDateTimeString());
        $this->sell($low, 1, 'pending');

        Sanctum::actingAs($shop->owner);
        $res = $this->getJson('/api/v1/seller/restock')->assertOk();

        $res->assertJsonPath('threshold', 2);
        $this->assertSame(['Esgotado procurado', 'Esgotado calmo', 'Pouco'], array_column($res->json('data'), 'product_name'));
        $res->assertJsonPath('data.0.sold_30d', 4)->assertJsonPath('data.0.stock', 0)
            ->assertJsonPath('data.2.sold_30d', 1)->assertJsonPath('data.1.sold_30d', 0);
        $this->assertSame($outQuiet->id, $res->json('data.1.variant_id'));
    }

    public function test_requires_a_verified_shop(): void
    {
        $shop = Shop::factory()->create();
        Sanctum::actingAs($shop->owner);
        $this->getJson('/api/v1/seller/restock')->assertForbidden();
    }

    public function test_orders_to_handle_filter_keeps_pending_and_confirmed_oldest_first(): void
    {
        $shop = Shop::factory()->verified()->create();
        $v = $this->variant($shop, 5);
        $this->sell($v, 1, 'pending');
        $this->sell($v, 1, 'ready');
        $this->sell($v, 1, 'confirmed');
        $this->sell($v, 1, 'delivered');

        Sanctum::actingAs($shop->owner);
        $all = $this->getJson('/api/v1/seller/orders')->assertOk()->json('data');
        $this->assertCount(4, $all);
        $todo = $this->getJson('/api/v1/seller/orders?to_handle=1')->assertOk()->json('data');
        $this->assertSame(['pending', 'confirmed'], array_map(fn ($o) => $o['items'][0]['status'], $todo));
    }
}
