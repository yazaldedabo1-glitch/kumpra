<?php

namespace Tests\Feature;

use App\Contracts\SmsSender;
use App\Enums\ShopStatus;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/** Dossier d'identité du vendeur : pièce recto/verso ou passeport, selfie vidéo, consultation admin. */
class ShopIdentityTest extends TestCase
{
    use RefreshDatabase;

    private Shop $shop;

    protected function setUp(): void
    {
        parent::setUp();

        Storage::fake('local');
        Storage::fake('public');
        $this->app->instance(SmsSender::class, new class implements SmsSender
        {
            public function send(string $phone, string $message): void {}
        });
        $this->shop = Shop::factory()->create();
        Sanctum::actingAs($this->shop->owner);
    }

    private function send(array $data): TestResponse
    {
        return $this->post('/api/v1/seller/shop/identity', $data, ['Accept' => 'application/json']);
    }

    private function video(): UploadedFile
    {
        return UploadedFile::fake()->create('selfie.mp4', 600, 'video/mp4');
    }

    public function test_seller_sends_id_card_front_back_and_selfie_one_by_one(): void
    {
        $this->getJson('/api/v1/seller/shop/identity')
            ->assertOk()
            ->assertJsonPath('data.complete', false)
            ->assertJsonPath('data.missing', ['document_type', 'front', 'back', 'selfie']);

        $this->send(['document_type' => 'national_id', 'document_number' => ' 123456 ', 'front' => UploadedFile::fake()->image('recto.jpg', 4000, 3000)])
            ->assertOk()
            ->assertJsonPath('data.has_front', true)
            ->assertJsonPath('data.document_number', '123456')
            ->assertJsonPath('data.missing', ['back', 'selfie']);

        $this->send(['back' => UploadedFile::fake()->image('verso.jpg', 1200, 800)])->assertOk();
        $this->send(['selfie' => $this->video()])
            ->assertOk()
            ->assertJsonPath('data.complete', true)
            ->assertJsonPath('data.missing', []);

        $identity = $this->shop->identity()->first();
        $this->assertNotNull($identity->submitted_at);
        Storage::disk('local')->assertExists([$identity->front_path, $identity->back_path, $identity->selfie_path]);
        $this->assertStringStartsWith("identity/{$this->shop->id}/", $identity->front_path);

        // photo réduite (lisible mais légère)
        [$w] = getimagesizefromstring(Storage::disk('local')->get($identity->front_path));
        $this->assertSame(1600, $w);

        // le dossier apparaît avec la boutique du vendeur
        $this->getJson('/api/v1/seller/shop')->assertJsonPath('data.identity.complete', true);
    }

    public function test_passport_needs_no_back(): void
    {
        $this->send([
            'document_type' => 'passport',
            'front' => UploadedFile::fake()->image('passaporte.jpg'),
            'selfie' => $this->video(),
        ])->assertOk()->assertJsonPath('data.complete', true);
    }

    public function test_new_photo_replaces_the_old_file(): void
    {
        $this->send(['document_type' => 'passport', 'front' => UploadedFile::fake()->image('a.jpg')])->assertOk();
        $old = $this->shop->identity()->first()->front_path;

        $this->send(['front' => UploadedFile::fake()->image('b.jpg')])->assertOk();

        Storage::disk('local')->assertMissing($old);
        $this->assertCount(1, Storage::disk('local')->files("identity/{$this->shop->id}"));
    }

    public function test_files_are_validated(): void
    {
        $this->send([])->assertJsonValidationErrors('document_type');
        $this->send(['document_type' => 'driving_licence'])->assertJsonValidationErrors('document_type');
        $this->send(['front' => UploadedFile::fake()->create('doc.pdf', 100, 'application/pdf')])->assertJsonValidationErrors('front');
        $this->send(['selfie' => UploadedFile::fake()->image('selfie.jpg')])->assertJsonValidationErrors('selfie');
        $this->send(['selfie' => UploadedFile::fake()->create('long.mp4', 20000, 'video/mp4')])->assertJsonValidationErrors('selfie');
    }

    public function test_files_are_never_public(): void
    {
        $this->send(['document_type' => 'passport', 'front' => UploadedFile::fake()->image('p.jpg')])
            ->assertOk()
            ->assertJsonMissingPath('data.front_path')
            ->assertJsonMissingPath('data.front_url');

        Storage::disk('public')->assertDirectoryEmpty('/');
        $this->getJson("/api/v1/shops/{$this->shop->slug}")->assertJsonMissingPath('data.identity');
    }

    public function test_verified_shop_cannot_change_its_dossier(): void
    {
        $this->shop->update(['status' => ShopStatus::Verified]);

        $this->send(['document_type' => 'passport'])->assertForbidden();
    }

    public function test_completing_the_dossier_after_a_rejection_sends_the_shop_back_for_review(): void
    {
        $this->shop->update(['status' => ShopStatus::Rejected, 'status_reason' => 'Falta o vídeo']);

        $this->send(['document_type' => 'passport', 'front' => UploadedFile::fake()->image('p.jpg')])->assertOk();
        $this->assertSame(ShopStatus::Rejected, $this->shop->fresh()->status, 'Incomplet : reste refusée');

        $this->send(['selfie' => $this->video()])->assertOk();
        $this->assertSame(ShopStatus::Pending, $this->shop->fresh()->status);
        $this->assertNull($this->shop->fresh()->status_reason);
    }

    public function test_admin_cannot_approve_without_a_complete_dossier(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/v1/admin/shops/{$this->shop->id}/approve")
            ->assertUnprocessable()
            ->assertJsonValidationErrors('identity');
        $this->assertSame(ShopStatus::Pending, $this->shop->fresh()->status);
    }

    public function test_suspended_shop_can_be_reactivated_without_dossier(): void
    {
        $this->shop->update(['status' => ShopStatus::Suspended]);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/v1/admin/shops/{$this->shop->id}/approve")->assertOk();
    }

    public function test_admin_sees_the_dossier_and_opens_each_file(): void
    {
        $this->send([
            'document_type' => 'national_id',
            'front' => UploadedFile::fake()->image('recto.jpg'),
            'back' => UploadedFile::fake()->image('verso.jpg'),
            'selfie' => $this->video(),
        ])->assertOk();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->getJson('/api/v1/admin/shops?status=pending')->assertJsonPath('data.0.identity.complete', true);
        $this->getJson("/api/v1/admin/shops/{$this->shop->id}")
            ->assertJsonPath('data.identity.document_type', 'national_id')
            ->assertJsonPath('data.identity.has_selfie', true);

        foreach (['front' => 'image/jpeg', 'back' => 'image/jpeg', 'selfie' => 'video/mp4'] as $file => $mime) {
            $res = $this->get("/api/v1/admin/shops/{$this->shop->id}/identity/{$file}")->assertOk();
            $this->assertStringStartsWith($mime, $res->headers->get('Content-Type'));
            $this->assertStringContainsString('no-store', $res->headers->get('Cache-Control'));
        }

        $this->get("/api/v1/admin/shops/{$this->shop->id}/identity/passport")->assertNotFound();
        // dossier complet, mais contrat pas encore accepté
        $this->postJson("/api/v1/admin/shops/{$this->shop->id}/approve")
            ->assertUnprocessable()
            ->assertJsonValidationErrors('contract');

        $this->shop->agreements()->create([
            'user_id' => $this->shop->user_id,
            'version' => config('kumpra.seller_contract.version'),
            'locale' => 'pt',
            'signer_name' => 'Vendedor',
            'phone' => $this->shop->owner->phone,
            'body' => 'x',
            'body_sha256' => hash('sha256', 'x'),
            'accepted_at' => now(),
        ]);
        $this->postJson("/api/v1/admin/shops/{$this->shop->id}/approve")->assertOk();
    }

    public function test_only_admins_open_the_files(): void
    {
        $this->send(['document_type' => 'passport', 'front' => UploadedFile::fake()->image('p.jpg')])->assertOk();

        // le vendeur lui-même passe par son résumé, pas par les fichiers
        $this->getJson("/api/v1/admin/shops/{$this->shop->id}/identity/front")->assertForbidden();

        Sanctum::actingAs(User::factory()->seller()->create());
        $this->getJson("/api/v1/admin/shops/{$this->shop->id}/identity/front")->assertForbidden();
    }

    public function test_missing_file_is_404_for_admin(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->get("/api/v1/admin/shops/{$this->shop->id}/identity/selfie")->assertNotFound();
    }
}
