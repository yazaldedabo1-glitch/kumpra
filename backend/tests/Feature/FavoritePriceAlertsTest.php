<?php

namespace Tests\Feature;

use App\Contracts\PushSender;
use App\Contracts\SmsSender;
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
}
