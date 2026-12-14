<?php

namespace Tests\Feature;

use App\Enums\ProductStatus;
use App\Models\Category;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use App\Models\User;
use Database\Seeders\CategorySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CatalogTest extends TestCase
{
    use RefreshDatabase;

    private function product(array $attributes = [], int $price = 10000, ?Shop $shop = null): Product
    {
        $product = Product::factory()->for($shop ?? Shop::factory()->verified()->create())->create($attributes);
        ProductVariant::factory()->for($product)->create(['price' => $price, 'stock' => 5]);

        return $product;
    }

    public function test_seeded_category_tree_is_translated(): void
    {
        $this->seed(CategorySeeder::class);

        $this->getJson('/api/v1/categories', ['Accept-Language' => 'fr'])
            ->assertOk()
            ->assertJsonCount(4, 'data')
            ->assertJsonPath('data.0.name', 'Téléphones et accessoires')
            ->assertJsonPath('data.1.children.0.name', 'Femme');
    }

    public function test_only_active_products_of_verified_shops_are_listed(): void
    {
        $visible = $this->product();
        $this->product(['status' => ProductStatus::PendingReview]);
        $this->product(shop: Shop::factory()->create()); // boutique en attente
        Product::factory()->create(); // sans variante

        $this->getJson('/api/v1/products')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $visible->id)
            ->assertJsonPath('data.0.price_from', 10000)
            ->assertJsonPath('data.0.currency', 'XOF')
            ->assertJsonMissingPath('data.0.status');
    }

    public function test_filters_by_category_including_subcategories_price_and_search(): void
    {
        $phones = Category::factory()->create(['slug' => 'telemoveis']);
        $smartphones = Category::factory()->create(['parent_id' => $phones->id]);
        $fashion = Category::factory()->create();

        $tecno = $this->product(['category_id' => $smartphones->id, 'name' => 'Tecno Spark 20'], 85000);
        $this->product(['category_id' => $phones->id, 'name' => 'Capa silicone'], 2500);
        $this->product(['category_id' => $fashion->id, 'name' => 'Pano di pinti'], 15000);

        $this->getJson('/api/v1/products?category=telemoveis')->assertJsonCount(2, 'data');
        $this->getJson('/api/v1/products?category=telemoveis&min_price=10000')
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $tecno->id);
        $this->getJson('/api/v1/products?q=spark')->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/products?sort=price_asc')->assertJsonPath('data.0.price_from', 2500);
        $this->getJson('/api/v1/products?sort=price_desc')->assertJsonPath('data.0.price_from', 85000);
    }

    public function test_product_page_by_slug(): void
    {
        $product = $this->product(['slug' => 'tecno-spark-20']);

        $this->getJson('/api/v1/products/tecno-spark-20')
            ->assertOk()
            ->assertJsonPath('data.id', $product->id)
            ->assertJsonPath('data.shop.slug', $product->shop->slug)
            ->assertJsonCount(1, 'data.variants');

        $this->getJson('/api/v1/products/inconnu')->assertNotFound();
    }

    public function test_seller_needs_a_verified_shop_to_add_products(): void
    {
        Sanctum::actingAs(Shop::factory()->create()->owner);

        $this->postJson('/api/v1/seller/products', [])->assertForbidden();
    }

    public function test_account_without_shop_gets_a_clear_message_in_seller_space(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->getJson('/api/v1/seller/products')->assertForbidden()->assertJsonPath('message', 'Esta conta não tem loja.');
        $this->getJson('/api/v1/seller/orders')->assertForbidden()->assertJsonPath('message', 'Esta conta não tem loja.');
    }

    public function test_seller_creates_product_which_goes_to_moderation_then_is_published(): void
    {
        $shop = Shop::factory()->verified()->create();
        $category = Category::factory()->create();
        Sanctum::actingAs($shop->owner);

        $id = $this->postJson('/api/v1/seller/products', [
            'name' => 'Sandálias de couro',
            'category_id' => $category->id,
            'variants' => [
                ['price' => 7500, 'stock' => 3, 'attributes' => ['taille' => '40']],
                ['price' => 7500, 'stock' => 0, 'attributes' => ['taille' => '42']],
            ],
        ])->assertCreated()
            ->assertJsonPath('data.status', 'pending_review')
            ->assertJsonCount(2, 'data.variants')
            ->json('data.id');

        $this->getJson('/api/v1/products')->assertJsonCount(0, 'data');

        Sanctum::actingAs(User::factory()->admin()->create());
        $this->getJson('/api/v1/admin/products?status=pending_review')->assertJsonCount(1, 'data');
        $this->postJson("/api/v1/admin/products/{$id}/approve")->assertOk()->assertJsonPath('data.status', 'active');

        $this->getJson('/api/v1/products')->assertJsonCount(1, 'data');
    }

    public function test_price_change_keeps_product_online_but_name_change_needs_review(): void
    {
        $product = $this->product();
        $variant = $product->variants->first();
        Sanctum::actingAs($product->shop->owner);

        $this->patchJson("/api/v1/seller/products/{$product->id}", [
            'variants' => [['id' => $variant->id, 'price' => 9000, 'stock' => 2]],
        ])->assertOk()->assertJsonPath('data.status', 'active')->assertJsonPath('data.variants.0.price', 9000);

        $this->patchJson("/api/v1/seller/products/{$product->id}", ['name' => 'Nouveau nom'])
            ->assertOk()
            ->assertJsonPath('data.status', 'pending_review');
    }

    public function test_rejected_product_shows_reason_and_returns_to_review_after_edit(): void
    {
        $product = $this->product(['status' => ProductStatus::PendingReview]);
        Sanctum::actingAs(User::factory()->admin()->create());
        $this->postJson("/api/v1/admin/products/{$product->id}/reject", ['reason' => 'Photo floue'])->assertOk();

        Sanctum::actingAs($product->shop->owner);
        $this->getJson("/api/v1/seller/products/{$product->id}")
            ->assertJsonPath('data.status', 'rejected')
            ->assertJsonPath('data.status_reason', 'Photo floue');
        $this->patchJson("/api/v1/seller/products/{$product->id}", ['description' => 'Nouvelle photo'])
            ->assertJsonPath('data.status', 'pending_review')
            ->assertJsonPath('data.status_reason', null);
    }

    public function test_seller_cannot_touch_another_shops_product(): void
    {
        $product = $this->product();
        Sanctum::actingAs(Shop::factory()->verified()->create()->owner);

        $this->getJson("/api/v1/seller/products/{$product->id}")->assertNotFound();
        $this->deleteJson("/api/v1/seller/products/{$product->id}")->assertNotFound();
    }

    public function test_seller_archives_product(): void
    {
        $product = $this->product();
        Sanctum::actingAs($product->shop->owner);

        $this->deleteJson("/api/v1/seller/products/{$product->id}")->assertNoContent();

        $this->assertSoftDeleted($product);
        $this->getJson('/api/v1/products')->assertJsonCount(0, 'data');
    }

    public function test_variant_validation(): void
    {
        $shop = Shop::factory()->verified()->create();
        Sanctum::actingAs($shop->owner);

        $this->postJson('/api/v1/seller/products', [
            'name' => 'X',
            'category_id' => 999,
            'variants' => [['price' => 0, 'stock' => -1]],
        ])->assertJsonValidationErrors(['name', 'category_id', 'variants.0.price', 'variants.0.stock']);
    }

    public function test_admin_manages_categories(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $id = $this->postJson('/api/v1/admin/categories', ['name' => ['pt' => 'Alimentação', 'fr' => 'Alimentation']])
            ->assertCreated()
            ->assertJsonPath('data.slug', 'alimentacao')
            ->json('data.id');

        $this->patchJson("/api/v1/admin/categories/{$id}", ['is_active' => false])->assertOk();
        $this->getJson('/api/v1/categories')->assertJsonCount(0, 'data');

        $this->product(['category_id' => $id]);
        $this->deleteJson("/api/v1/admin/categories/{$id}")->assertStatus(409);
    }

    public function test_admin_builds_two_level_menu_with_icons_and_order(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $food = $this->postJson('/api/v1/admin/categories', ['name' => ['pt' => 'Alimentação'], 'icon' => 'comida'])->assertCreated()->json('data');
        $kids = $this->postJson('/api/v1/admin/categories', ['name' => ['pt' => 'Bebé'], 'icon' => 'bebe'])->json('data');
        $this->assertGreaterThan($food['position'], $kids['position']); // ajoutée à la fin

        $rice = $this->postJson('/api/v1/admin/categories', ['name' => ['pt' => 'Arroz e cereais'], 'parent_id' => $food['id']])->assertCreated()->json('data');
        // pas de troisième niveau, pas d'icône inconnue
        $this->postJson('/api/v1/admin/categories', ['name' => ['pt' => 'Arroz basmati'], 'parent_id' => $rice['id']])->assertJsonValidationErrors('parent_id');
        $this->postJson('/api/v1/admin/categories', ['name' => ['pt' => 'X'], 'icon' => '🍚'])->assertJsonValidationErrors('icon');
        $this->patchJson("/api/v1/admin/categories/{$food['id']}", ['parent_id' => $kids['id']])->assertJsonValidationErrors('parent_id');

        // ordre : Bebé avant Alimentação ; traduction kriol ajoutée sans perdre le portugais
        $this->patchJson("/api/v1/admin/categories/{$kids['id']}", ['position' => 0])->assertOk();
        $this->patchJson("/api/v1/admin/categories/{$food['id']}", ['name' => ['kea' => 'Kumida']])->assertOk()->assertJsonPath('data.names.pt', 'Alimentação');

        $this->getJson('/api/v1/categories')
            ->assertJsonPath('data.0.slug', 'bebe')
            ->assertJsonPath('data.1.icon', 'comida')
            ->assertJsonPath('data.1.children.0.slug', 'arroz-e-cereais');

        $this->product(['category_id' => $rice['id']]);
        $this->getJson('/api/v1/admin/categories')->assertJsonFragment(['slug' => 'arroz-e-cereais', 'products_count' => 1]);
    }

    public function test_best_selling_sort_counts_sold_items_except_cancelled(): void
    {
        $quiet = $this->product(['name' => 'Pouco vendido']);
        $star = $this->product(['name' => 'Muito vendido']);
        $cancelled = $this->product(['name' => 'Anulado']);
        $sell = function (Product $p, int $qty, string $status = 'delivered') {
            $order = Order::factory()->create();
            OrderItem::create(['order_id' => $order->id, 'shop_id' => $p->shop_id, 'product_variant_id' => $p->variants()->first()->id, 'product_name' => $p->name,
                'unit_price' => 1000, 'quantity' => $qty, 'line_total' => 1000 * $qty, 'status' => $status]);
        };
        $sell($star, 3);
        $sell($star, 2, 'pending');
        $sell($quiet, 1);
        $sell($cancelled, 9, 'cancelled');

        $this->getJson('/api/v1/products?sort=best_selling')
            ->assertOk()
            ->assertJsonPath('data.0.name', 'Muito vendido')
            ->assertJsonPath('data.0.sold_count', 5)
            ->assertJsonPath('data.1.name', 'Pouco vendido')
            ->assertJsonPath('data.2.sold_count', 0)
            ->assertJsonStructure(['data' => [['rating' => ['average', 'count']]]]);
    }

    public function test_search_matches_category_names_and_hides_suspended_shops(): void
    {
        $phones = Category::factory()->create(['name' => ['pt' => 'Telemóveis', 'fr' => 'Téléphones']]);
        $tecno = $this->product(['category_id' => $phones->id, 'name' => 'Tecno Spark 20']);
        $this->product(['name' => 'Pano di pinti']);

        $this->getJson('/api/v1/products?q=Spark')->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $tecno->id);
        // le moteur « collection » des tests ne cherche que dans les colonnes ; Meilisearch cherche aussi dans les catégories
        $this->assertContains('Téléphones', $tecno->toSearchableArray()['category_names']);

        $this->assertSame([
            'id', 'name', 'description', 'shop_id', 'shop_name', 'category_ids', 'category_names', 'price_min', 'in_stock', 'published_at',
        ], array_keys($tecno->toSearchableArray()));

        Sanctum::actingAs(User::factory()->admin()->create());
        $this->postJson("/api/v1/admin/shops/{$tecno->shop_id}/suspend", ['reason' => 'Fraude'])->assertOk();
        $this->assertFalse($tecno->fresh()->shouldBeSearchable());
        $this->getJson('/api/v1/products?q=Spark')->assertJsonCount(0, 'data');
    }

    public function test_admin_lists_all_products_of_a_shop_with_filters(): void
    {
        [$a, $b] = Shop::factory()->count(2)->create();
        Product::factory()->for($a)->create(['name' => 'Tecno Spark 20', 'status' => ProductStatus::Active]);
        Product::factory()->for($a)->create(['name' => 'Capa Tecno', 'status' => ProductStatus::PendingReview]);
        Product::factory()->for($a)->create(['name' => 'Velho', 'status' => ProductStatus::Archived]);
        Product::factory()->for($b)->create(['name' => 'Vestido', 'status' => ProductStatus::Active]);

        $this->getJson("/api/v1/admin/products?shop_id={$a->id}")->assertUnauthorized();
        Sanctum::actingAs(User::factory()->admin()->create());
        // tous les produits de la boutique, sauf archivés
        $this->getJson("/api/v1/admin/products?shop_id={$a->id}")->assertOk()->assertJsonCount(2, 'data');
        $this->getJson("/api/v1/admin/products?shop_id={$a->id}&status=archived")->assertJsonCount(1, 'data');
        $this->getJson("/api/v1/admin/products?shop_id={$a->id}&status=active")->assertJsonPath('data.0.name', 'Tecno Spark 20');
        $this->getJson('/api/v1/admin/products?q=tecno')->assertJsonCount(2, 'data');
        $this->getJson('/api/v1/admin/products')->assertJsonCount(3, 'data');
    }
}
