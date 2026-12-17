<?php

namespace Tests\Feature;

use App\Contracts\SmsSender;
use App\Enums\ShopStatus;
use App\Enums\UserRole;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SellerOnboardingTest extends TestCase
{
    use RefreshDatabase;

    /** @var array<int, array{phone: string, message: string}> */
    private array $sent = [];

    protected function setUp(): void
    {
        parent::setUp();

        $this->app->instance(SmsSender::class, new class($this->sent) implements SmsSender
        {
            public function __construct(private array &$sent) {}

            public function send(string $phone, string $message): void
            {
                $this->sent[] = compact('phone', 'message');
            }
        });
    }

    private function applyForShop(User $user, array $data = []): TestResponse
    {
        Sanctum::actingAs($user);

        return $this->postJson('/api/v1/seller/shop', $data + [
            'name' => 'Loja da Fatu',
            'neighborhood' => 'Bandim',
            'whatsapp' => '966 00 11 22',
        ]);
    }

    public function test_customer_applies_for_a_shop_which_stays_pending(): void
    {
        $user = User::factory()->create(['phone' => '+245955000001']);

        $this->applyForShop($user)
            ->assertCreated()
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.slug', 'loja-da-fatu')
            ->assertJsonPath('data.phone', '+245955000001')
            ->assertJsonPath('data.whatsapp', '+245966001122');

        $this->assertSame(UserRole::Customer, $user->fresh()->role, 'Le rôle vendeur arrive à la validation');
    }

    public function test_user_can_have_only_one_shop(): void
    {
        $user = User::factory()->create();
        $this->applyForShop($user)->assertCreated();

        $this->applyForShop($user, ['name' => 'Autre'])->assertStatus(409);
    }

    public function test_application_is_validated(): void
    {
        $this->applyForShop(User::factory()->create(), ['name' => '', 'whatsapp' => '123'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('name');
    }

    public function test_seller_sees_and_updates_own_shop(): void
    {
        $shop = Shop::factory()->create();
        Sanctum::actingAs($shop->owner);

        $this->getJson('/api/v1/seller/shop')->assertOk()->assertJsonPath('data.id', $shop->id);
        $this->patchJson('/api/v1/seller/shop', ['description' => 'Telemóveis e acessórios'])
            ->assertOk()
            ->assertJsonPath('data.description', 'Telemóveis e acessórios');
    }

    public function test_user_without_shop_gets_404(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/v1/seller/shop')->assertNotFound();
    }

    public function test_admin_routes_are_forbidden_to_non_admins(): void
    {
        Sanctum::actingAs(User::factory()->seller()->create());

        $this->getJson('/api/v1/admin/shops')->assertForbidden();
    }

    public function test_admin_lists_pending_shops_oldest_first(): void
    {
        $old = Shop::factory()->create(['created_at' => now()->subDays(2)]);
        Shop::factory()->create();
        Shop::factory()->verified()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->getJson('/api/v1/admin/shops?status=pending')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $old->id)
            ->assertJsonStructure(['data' => [['owner' => ['phone']]], 'meta' => ['total']]);
    }

    public function test_admin_approves_shop_owner_becomes_seller_and_gets_sms(): void
    {
        $owner = User::factory()->create(['locale' => 'fr']);
        $shop = Shop::factory()->withIdentity()->withContract()->for($owner, 'owner')->create();
        $admin = User::factory()->admin()->create();
        Sanctum::actingAs($admin);

        $this->postJson("/api/v1/admin/shops/{$shop->id}/approve")
            ->assertOk()
            ->assertJsonPath('data.status', 'verified');

        $shop->refresh();
        $this->assertTrue($shop->isVerified());
        $this->assertSame($admin->id, $shop->verified_by);
        $this->assertSame(UserRole::Seller, $owner->fresh()->role);
        $this->assertSame($owner->phone, $this->sent[0]['phone']);
        $this->assertStringContainsString('est validée', $this->sent[0]['message']);
    }

    public function test_rejected_shop_can_be_corrected_and_resubmitted(): void
    {
        $shop = Shop::factory()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/v1/admin/shops/{$shop->id}/reject", ['reason' => 'Photos manquantes'])
            ->assertOk()
            ->assertJsonPath('data.status', 'rejected')
            ->assertJsonPath('data.status_reason', 'Photos manquantes');
        $this->assertStringContainsString('Photos manquantes', $this->sent[0]['message']);

        Sanctum::actingAs($shop->owner);
        $this->patchJson('/api/v1/seller/shop', ['description' => 'Corrigé'])
            ->assertOk()
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.status_reason', null);
    }

    public function test_reject_requires_a_reason(): void
    {
        $shop = Shop::factory()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/v1/admin/shops/{$shop->id}/reject")->assertJsonValidationErrors('reason');
        $this->assertSame(ShopStatus::Pending, $shop->fresh()->status);
    }

    public function test_only_verified_shops_can_be_suspended(): void
    {
        $pending = Shop::factory()->create();
        $verified = Shop::factory()->verified()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/v1/admin/shops/{$pending->id}/suspend", ['reason' => 'Fraude'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('status');

        $this->postJson("/api/v1/admin/shops/{$verified->id}/suspend", ['reason' => 'Fraude'])
            ->assertOk()
            ->assertJsonPath('data.status', 'suspended');
    }

    public function test_make_admin_command(): void
    {
        $this->artisan('kumpra:make-admin', ['phone' => '955 99 88 77', 'name' => 'Yaz'])->assertSuccessful();

        $this->assertSame(UserRole::Admin, User::where('phone', '+245955998877')->first()->role);
        $this->artisan('kumpra:make-admin', ['phone' => '123'])->assertFailed();
    }
}
