<?php

namespace Tests\Feature;

use App\Enums\DeliveryStatus;
use App\Enums\PaymentMethod;
use App\Enums\PaymentStatus;
use App\Enums\ShopStatus;
use App\Enums\UserRole;
use App\Models\Address;
use App\Models\Cart;
use App\Models\Category;
use App\Models\Order;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Review;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class DataModelTest extends TestCase
{
    use RefreshDatabase;

    public function test_all_tables_are_created(): void
    {
        foreach ([
            'users', 'shops', 'categories', 'products', 'product_variants', 'product_images',
            'addresses', 'carts', 'cart_items', 'orders', 'order_items', 'deliveries',
            'payments', 'payouts', 'reviews',
        ] as $table) {
            $this->assertTrue(Schema::hasTable($table), "Table manquante : {$table}");
        }
    }

    public function test_users_are_identified_by_unique_phone(): void
    {
        User::factory()->create(['phone' => '+245955000001']);

        $this->expectException(QueryException::class);
        User::factory()->create(['phone' => '+245955000001']);
    }

    public function test_user_defaults_to_customer_role_and_portuguese(): void
    {
        $user = User::create(['phone' => '+245955000002'])->fresh();

        $this->assertSame(UserRole::Customer, $user->role);
        $this->assertSame('pt', $user->locale);
        $this->assertNull($user->password);
    }

    public function test_seller_shop_starts_pending_verification(): void
    {
        $shop = Shop::factory()->create()->fresh();

        $this->assertSame(ShopStatus::Pending, $shop->status);
        $this->assertFalse($shop->isVerified());
        $this->assertSame(UserRole::Seller, $shop->owner->role);
    }

    public function test_category_tree_and_translated_name(): void
    {
        $parent = Category::factory()->create(['name' => ['pt' => 'Telemóveis', 'fr' => 'Téléphones']]);
        $child = Category::factory()->create(['parent_id' => $parent->id]);

        $this->assertTrue($child->parent->is($parent));
        $this->assertCount(1, $parent->children);
        $this->assertSame('Téléphones', $parent->localizedName('fr'));
        $this->assertSame('Telemóveis', $parent->localizedName('kea'));
    }

    public function test_variant_stores_integer_price_and_json_attributes(): void
    {
        $variant = ProductVariant::factory()->create([
            'price' => 15000,
            'attributes' => ['taille' => 'M', 'couleur' => 'noir'],
        ])->fresh();

        $this->assertSame(15000, $variant->price);
        $this->assertSame('noir', $variant->attributes['couleur']);
    }

    public function test_cart_holds_each_variant_once(): void
    {
        $cart = Cart::create(['user_id' => User::factory()->create()->id]);
        $variant = ProductVariant::factory()->create();
        $cart->items()->create(['product_variant_id' => $variant->id, 'quantity' => 2]);

        $this->expectException(QueryException::class);
        $cart->items()->create(['product_variant_id' => $variant->id, 'quantity' => 1]);
    }

    public function test_multi_vendor_order_with_cash_delivery_flow(): void
    {
        $customer = User::factory()->create();
        $address = Address::factory()->for($customer)->create();
        $courier = User::factory()->courier()->create();
        [$variantA, $variantB] = [ProductVariant::factory()->create(['price' => 10000]), ProductVariant::factory()->create(['price' => 2500])];

        $order = Order::factory()->for($customer, 'customer')->create([
            'address_id' => $address->id,
            'subtotal' => 15000,
            'delivery_fee' => 1000,
            'total' => 16000,
        ]);

        foreach ([[$variantA, 1], [$variantB, 2]] as [$variant, $qty]) {
            $order->items()->create([
                'shop_id' => $variant->product->shop_id,
                'product_variant_id' => $variant->id,
                'product_name' => $variant->product->name,
                'unit_price' => $variant->price,
                'quantity' => $qty,
                'line_total' => $variant->price * $qty,
            ]);
        }

        $delivery = $order->deliveries()->create([
            'courier_id' => $courier->id,
            'status' => DeliveryStatus::Assigned,
            'cash_to_collect' => $order->total,
        ]);
        $order->payments()->create([
            'method' => PaymentMethod::CashOnDelivery,
            'status' => PaymentStatus::Pending,
            'amount' => $order->total,
        ]);

        $order->refresh();
        $this->assertCount(2, $order->itemsByShop(), 'La commande doit être découpée par vendeur');
        $this->assertSame(15000, $order->items->sum('line_total'));
        $this->assertTrue($delivery->courier->is($courier));
        $this->assertCount(1, $courier->deliveries);
        $this->assertSame(PaymentMethod::CashOnDelivery, $order->payment_method);
        $this->assertSame(16000, $order->payments->first()->amount);
    }

    public function test_review_is_unique_per_purchased_item(): void
    {
        $order = Order::factory()->create();
        $variant = ProductVariant::factory()->create();
        $item = $order->items()->create([
            'shop_id' => $variant->product->shop_id,
            'product_variant_id' => $variant->id,
            'product_name' => $variant->product->name,
            'unit_price' => $variant->price,
            'quantity' => 1,
            'line_total' => $variant->price,
        ]);

        Review::create(['user_id' => $order->user_id, 'product_id' => $variant->product_id, 'order_item_id' => $item->id, 'rating' => 5]);
        $this->assertSame(1, Product::find($variant->product_id)->reviews()->count());

        $this->expectException(QueryException::class);
        Review::create(['user_id' => $order->user_id, 'product_id' => $variant->product_id, 'order_item_id' => $item->id, 'rating' => 4]);
    }
}
