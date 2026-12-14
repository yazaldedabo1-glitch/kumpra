<?php

namespace Tests\Feature;

use App\Contracts\PushSender;
use App\Contracts\SmsSender;
use App\Models\Banner;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use App\Models\User;
use App\Services\Notifications\Notifier;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FavoritePriceAlertsTest extends TestCase
{
    use RefreshDatabase;

    private array $pushed = [];

    private array $sms = [];

    protected function setUp(): void
    {
        parent::setUp();
        $push = new class($this->pushed) implements PushSender
        {
            public function __construct(private array &$sent) {}

            public function send(string $token, string $title, string $body, array $data = []): void
            {
                $this->sent[] = compact('token', 'body', 'data');
            }
        };
        $sms = new class($this->sms) implements SmsSender
        {
            public function __construct(private array &$sent) {}

            public function send(string $phone, string $message): void
            {
                $this->sent[] = $phone;
            }
        };
        $this->app->instance(Notifier::class, new Notifier($sms, ['push', 'sms'], [], $push));
    }

    private function changePrice(Product $product, ProductVariant $variant, int $price, ?int $compareAt = null): void
    {
        Sanctum::actingAs($product->shop->owner);
        $this->patchJson("/api/v1/seller/products/{$product->id}", [
            'variants' => [['id' => $variant->id, 'price' => $price, 'compare_at_price' => $compareAt, 'stock' => 4]],
        ])->assertOk();
    }

    public function test_customer_is_told_once_when_a_favorite_gets_cheaper(): void
    {
        $product = Product::factory()->for(Shop::factory()->verified()->create())->create(['name' => 'Tecno Spark 20']);
        $variant = ProductVariant::factory()->for($product)->create(['price' => 80000, 'stock' => 4]);

        $fan = User::factory()->create(['locale' => 'pt']);
        $fan->deviceTokens()->create(['token' => 'fcm-fan']);
        $quiet = User::factory()->create();
        $quiet->deviceTokens()->create(['token' => 'fcm-quiet']);
        $noApp = User::factory()->create(); // pas d'app : pas de SMS pour une alerte de prix

        foreach ([$fan, $quiet, $noApp] as $user) {
            Sanctum::actingAs($user);
            $this->postJson('/api/v1/favorites', ['product_id' => $product->id])->assertNoContent();
        }
        Sanctum::actingAs($quiet);
        $this->patchJson('/api/v1/me', ['notify_favorites' => false])->assertOk()->assertJsonPath('data.notify_favorites', false);

        // hausse : rien
        $this->changePrice($product, $variant, 85000);
        $this->assertSame([], $this->pushed);

        // promotion (prix barré) : une alerte, avec la fiche à ouvrir
        $this->changePrice($product, $variant, 72000, 85000);
        $this->assertCount(1, $this->pushed);
        $this->assertSame('fcm-fan', $this->pushed[0]['token']);
        $this->assertSame($product->slug, $this->pushed[0]['data']['product']);
        $this->assertStringContainsString('72 000', $this->pushed[0]['body']);
        $this->assertStringContainsString('85 000', $this->pushed[0]['body']);
        $this->assertSame([], $this->sms);

        // même prix renvoyé (stock modifié) : pas de nouvelle alerte
        $this->changePrice($product, $variant, 72000, 85000);
        $this->assertCount(1, $this->pushed);

        // nouvelle baisse : nouvelle alerte
        $this->changePrice($product, $variant, 70000, 85000);
        $this->assertCount(2, $this->pushed);
    }

    public function test_web_form_price_change_keeps_product_online_and_alerts(): void
    {
        $product = Product::factory()->for(Shop::factory()->verified()->create())->create(['name' => 'Tecno Spark 20']);
        $variant = ProductVariant::factory()->for($product)->create(['price' => 70000, 'stock' => 4]);
        $fan = User::factory()->create();
        $fan->deviceTokens()->create(['token' => 'fcm-fan']);
        Sanctum::actingAs($fan);
        $this->postJson('/api/v1/favorites', ['product_id' => $product->id])->assertNoContent();

        // le formulaire web renvoie nom, catégorie et draft=false avec le nouveau prix
        Sanctum::actingAs($product->shop->owner);
        $this->patchJson("/api/v1/seller/products/{$product->id}", [
            'name' => 'Tecno Spark 20', 'category_id' => $product->category_id, 'draft' => false,
            'variants' => [['id' => $variant->id, 'price' => 62000, 'stock' => 4]],
        ])->assertOk()->assertJsonPath('data.status', 'active');
        $this->assertCount(1, $this->pushed);
    }

    public function test_alert_is_sent_when_admin_approves_a_cheaper_product(): void
    {
        $product = Product::factory()->for(Shop::factory()->verified()->create())->create();
        $variant = ProductVariant::factory()->for($product)->create(['price' => 70000, 'stock' => 4]);
        $fan = User::factory()->create();
        $fan->deviceTokens()->create(['token' => 'fcm-fan']);
        Sanctum::actingAs($fan);
        $this->postJson('/api/v1/favorites', ['product_id' => $product->id])->assertNoContent();

        // renommé (donc en modération) et moins cher : rien tant qu'il est masqué, l'alerte part à l'approbation
        Sanctum::actingAs($product->shop->owner);
        $this->patchJson("/api/v1/seller/products/{$product->id}", [
            'name' => 'Nouveau nom', 'variants' => [['id' => $variant->id, 'price' => 62000, 'stock' => 4]],
        ])->assertOk()->assertJsonPath('data.status', 'pending_review');
        $this->assertSame([], $this->pushed);

        Sanctum::actingAs(User::factory()->admin()->create());
        $this->postJson("/api/v1/admin/products/{$product->id}/approve")->assertOk();
        $this->assertCount(1, $this->pushed);
        $this->assertStringContainsString('62 000', $this->pushed[0]['body']);
    }

    public function test_hidden_product_sends_no_alert(): void
    {
        $product = Product::factory()->for(Shop::factory()->verified()->create())->create();
        $variant = ProductVariant::factory()->for($product)->create(['price' => 5000, 'stock' => 4]);
        $fan = User::factory()->create();
        $fan->deviceTokens()->create(['token' => 'fcm-fan']);
        Sanctum::actingAs($fan);
        $this->postJson('/api/v1/favorites', ['product_id' => $product->id])->assertNoContent();

        $product->update(['status' => 'draft']);
        $this->changePrice($product, $variant, 4000);
        $this->assertSame([], $this->pushed);
    }

    public function test_seller_sees_favorite_counts_and_runs_a_promotion(): void
    {
        $shop = Shop::factory()->verified()->create();
        $popular = Product::factory()->for($shop)->create(['name' => 'Tecno Spark 20']);
        $variant = ProductVariant::factory()->for($popular)->create(['price' => 80000, 'compare_at_price' => null, 'stock' => 4]);
        $quiet = Product::factory()->for($shop)->create();
        ProductVariant::factory()->for($quiet)->create(['price' => 5000, 'stock' => 4]);

        foreach (range(1, 3) as $i) {
            $fan = User::factory()->create();
            $fan->deviceTokens()->create(['token' => "fcm-{$i}"]);
            Sanctum::actingAs($fan);
            $this->postJson('/api/v1/favorites', ['product_id' => $popular->id])->assertNoContent();
        }

        Sanctum::actingAs($shop->owner);
        $this->getJson('/api/v1/seller/products')->assertOk()->assertJsonPath('data.1.favorites_count', 3)->assertJsonPath('data.0.favorites_count', 0);
        $this->getJson('/api/v1/seller/products?favorited=1')->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $popular->id)
            ->assertJsonMissingPath('data.0.favorited_by');
        $this->assertArrayNotHasKey('favorites_count', $this->getJson("/api/v1/products/{$popular->slug}")->json('data'));

        // -10 % : 72 000 avec 80 000 barré, les 3 clients prévenus, le produit reste en ligne
        $this->postJson("/api/v1/seller/products/{$popular->id}/promotion", ['percent' => 10])->assertOk()
            ->assertJsonPath('notified', 3)
            ->assertJsonPath('data.status', 'active')
            ->assertJsonPath('data.variants.0.price', 72000)
            ->assertJsonPath('data.variants.0.compare_at_price', 80000);
        $this->assertCount(3, $this->pushed);

        // nouvelle promo : calculée depuis le prix normal (80 000), pas depuis 72 000
        $this->postJson("/api/v1/seller/products/{$popular->id}/promotion", ['percent' => 20])->assertOk()
            ->assertJsonPath('data.variants.0.price', 64000)->assertJsonPath('data.variants.0.compare_at_price', 80000);
        $this->assertCount(6, $this->pushed);

        // fin de la promo : retour à 80 000, aucune alerte
        $this->deleteJson("/api/v1/seller/products/{$popular->id}/promotion")->assertOk()
            ->assertJsonPath('data.variants.0.price', 80000)->assertJsonPath('data.variants.0.compare_at_price', null);
        $this->assertCount(6, $this->pushed);
        $this->assertSame(80000, $variant->fresh()->price);

        $this->postJson("/api/v1/seller/products/{$popular->id}/promotion", ['percent' => 90])->assertUnprocessable();

        // produit d'une autre boutique : refusé
        $other = Product::factory()->for(Shop::factory()->verified()->create())->create();
        $this->postJson("/api/v1/seller/products/{$other->id}/promotion", ['percent' => 10])->assertNotFound();
    }

    public function test_seller_promotion_appears_in_home_carousel(): void
    {
        $shop = Shop::factory()->verified()->create(['name' => 'Loja Djassi']);
        $product = Product::factory()->for($shop)->create(['name' => 'Tecno Spark 20']);
        ProductVariant::factory()->for($product)->create(['price' => 80000, 'compare_at_price' => null, 'stock' => 4]);
        Banner::create(['title' => 'Black Friday', 'position' => 0]);

        Sanctum::actingAs($shop->owner);
        $this->postJson("/api/v1/seller/products/{$product->id}/promotion", ['percent' => 15])->assertOk();

        $this->getJson('/api/v1/banners', ['Accept-Language' => 'pt'])->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.title', 'Black Friday') // les bannières de l'équipe d'abord
            ->assertJsonPath('data.1.source', 'seller')
            ->assertJsonPath('data.1.title', '−15 % · Tecno Spark 20')
            ->assertJsonPath('data.1.subtitle', '68 000 FCFA em vez de 80 000 · Loja Djassi')
            ->assertJsonPath('data.1.link_type', 'product')
            ->assertJsonPath('data.1.link_value', $product->slug);
        $this->app['auth']->forgetGuards();
        $this->getJson('/api/v1/banners', ['Accept-Language' => 'fr'])
            ->assertJsonPath('data.1.subtitle', '68 000 FCFA au lieu de 80 000 · Loja Djassi');

        // l'admin coupe la bannière : une nouvelle promo ne la rallume pas
        Banner::where('product_id', $product->id)->update(['is_active' => false]);
        Sanctum::actingAs($shop->owner);
        $this->postJson("/api/v1/seller/products/{$product->id}/promotion", ['percent' => 20])->assertOk();
        $this->assertFalse(Banner::where('product_id', $product->id)->first()->is_active);
        Banner::where('product_id', $product->id)->update(['is_active' => true]);

        // produit retiré de la vente : plus dans le carrousel
        $product->update(['status' => 'draft']);
        $this->getJson('/api/v1/banners')->assertJsonCount(1, 'data');
        $product->update(['status' => 'active']);

        // fin de la promo : bannière supprimée
        $this->deleteJson("/api/v1/seller/products/{$product->id}/promotion")->assertOk();
        $this->getJson('/api/v1/banners')->assertJsonCount(1, 'data');
        $this->assertSame(0, Banner::whereNotNull('product_id')->count());
    }
}
