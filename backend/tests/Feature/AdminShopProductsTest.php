<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/** L'équipe Kumpra saisit les produits d'un vendeur peu à l'aise avec l'outil. */
class AdminShopProductsTest extends TestCase
{
    use RefreshDatabase;

    private function payload(array $overrides = []): array
    {
        return [
            'name' => 'Pano di pinti',
            'category_id' => Category::factory()->create()->id,
            'variants' => [['price' => 12000, 'stock' => 4]],
            ...$overrides,
        ];
    }

    public function test_admin_creates_published_product_with_photo_for_a_shop(): void
    {
        Storage::fake('public');
        $shop = Shop::factory()->verified()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $id = $this->postJson("/api/v1/admin/shops/{$shop->id}/products", $this->payload())
            ->assertCreated()
            ->assertJsonPath('data.status', 'active')
            ->json('data.id');

        $product = Product::findOrFail($id);
        $this->assertSame($shop->id, $product->shop_id);
        $this->assertNotNull($product->published_at);

        $this->post("/api/v1/admin/products/{$id}/images", [
            'image' => UploadedFile::fake()->image('pano.jpg', 800, 800),
        ], ['Accept' => 'application/json'])->assertCreated()->assertJsonCount(1, 'data.images');

        $this->getJson("/api/v1/admin/shops/{$shop->id}/products")->assertOk()->assertJsonCount(1, 'data');
        $this->getJson("/api/v1/admin/products/{$id}")->assertOk()->assertJsonPath('data.name', 'Pano di pinti')->assertJsonPath('data.shop.id', $shop->id);
        $this->getJson('/api/v1/products')->assertJsonCount(1, 'data');

        // le vendeur retrouve le produit dans son espace
        Sanctum::actingAs($shop->owner);
        $this->getJson('/api/v1/seller/products')->assertJsonCount(1, 'data');
    }

    public function test_admin_draft_stays_hidden_and_edit_does_not_send_back_to_moderation(): void
    {
        $shop = Shop::factory()->verified()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $id = $this->postJson("/api/v1/admin/shops/{$shop->id}/products", $this->payload(['draft' => true]))
            ->assertCreated()
            ->assertJsonPath('data.status', 'draft')
            ->json('data.id');
        $this->getJson('/api/v1/products')->assertJsonCount(0, 'data');

        $this->putJson("/api/v1/admin/products/{$id}", ['draft' => false])->assertOk()->assertJsonPath('data.status', 'active');
        $this->putJson("/api/v1/admin/products/{$id}", ['name' => 'Pano novo'])
            ->assertOk()
            ->assertJsonPath('data.status', 'active')
            ->assertJsonPath('data.name', 'Pano novo');
    }

    public function test_admin_can_edit_a_seller_product_without_moderation(): void
    {
        $product = Product::factory()->for(Shop::factory()->verified()->create())->create();
        $variant = ProductVariant::factory()->for($product)->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->putJson("/api/v1/admin/products/{$product->id}", [
            'name' => 'Nome corrigido',
            'variants' => [['id' => $variant->id, 'price' => 5000, 'stock' => 1]],
        ])->assertOk()->assertJsonPath('data.status', 'active')->assertJsonPath('data.variants.0.price', 5000);
    }

    public function test_shop_must_be_verified_and_only_admins_can_do_this(): void
    {
        $pending = Shop::factory()->create();
        $verified = Shop::factory()->verified()->create();

        Sanctum::actingAs(User::factory()->admin()->create());
        $this->postJson("/api/v1/admin/shops/{$pending->id}/products", $this->payload())->assertForbidden();
        $this->postJson('/api/v1/admin/shops/999999/products', $this->payload())->assertNotFound();

        Sanctum::actingAs($verified->owner);
        $this->postJson("/api/v1/admin/shops/{$verified->id}/products", $this->payload())->assertForbidden();
    }

    public function test_admin_lists_verified_shops_for_the_shop_picker(): void
    {
        Shop::factory()->verified()->count(25)->create();
        Shop::factory()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->getJson('/api/v1/admin/shops?status=verified&per_page=200')->assertOk()->assertJsonCount(25, 'data');
        $this->getJson('/api/v1/admin/shops?per_page=500')->assertJsonValidationErrors('per_page');
    }
}
