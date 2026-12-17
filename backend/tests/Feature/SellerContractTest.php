<?php

namespace Tests\Feature;

use App\Contracts\SmsSender;
use App\Enums\ShopStatus;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/** Contrat vendeur : lecture en trois langues, acceptation, copie PDF, exigé avant la validation. */
class SellerContractTest extends TestCase
{
    use RefreshDatabase;

    private Shop $shop;

    protected function setUp(): void
    {
        parent::setUp();

        $this->app->instance(SmsSender::class, new class implements SmsSender
        {
            public function send(string $phone, string $message): void {}
        });
        $this->shop = Shop::factory()->withIdentity()->create(['commission_bps' => 1250]);
        Sanctum::actingAs($this->shop->owner);
    }

    private function accept(array $override = [])
    {
        return $this->postJson('/api/v1/seller/contract', [
            'version' => config('kumpra.seller_contract.version'),
            'locale' => 'kea',
            'signer_name' => 'Aua Djaló',
            'accepted' => true,
            'channel' => 'app-vendeur',
            ...$override,
        ]);
    }

    public function test_seller_reads_the_contract_in_three_languages_with_its_commission(): void
    {
        $res = $this->getJson('/api/v1/seller/contract')
            ->assertOk()
            ->assertJsonPath('data.version', config('kumpra.seller_contract.version'))
            ->assertJsonPath('data.accepted', null)
            ->assertJsonPath('data.needs_acceptance', true);

        foreach (['pt', 'kea', 'fr'] as $locale) {
            $text = $res->json("data.texts.{$locale}");
            $this->assertNotEmpty($text['title']);
            $this->assertStringContainsString('12,5 %', $text['body']);
            $this->assertStringNotContainsString('{', $text['body']);
        }
    }

    public function test_user_without_shop_can_read_the_default_contract(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/v1/seller/contract')
            ->assertOk()
            ->assertJsonPath('data.needs_acceptance', true);
        $this->assertStringContainsString('10 %', $this->getJson('/api/v1/seller/contract')->json('data.texts.pt.body'));
        $this->accept()->assertNotFound();
    }

    public function test_contract_can_be_read_before_signing_up(): void
    {
        $this->app['auth']->forgetGuards();
        $res = $this->getJson('/api/v1/seller-contract')->assertOk()
            ->assertJsonPath('data.version', config('kumpra.seller_contract.version'))
            ->assertJsonPath('data.accepted', null);
        $this->assertStringContainsString('10 %', $res->json('data.texts.kea.body'));
    }

    public function test_seller_must_tick_the_box_and_type_a_name(): void
    {
        $this->accept(['accepted' => false, 'signer_name' => ''])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['accepted', 'signer_name']);
        $this->accept(['version' => '2000-01'])->assertUnprocessable()->assertJsonValidationErrors('version');
        $this->assertSame(0, $this->shop->agreements()->count());
    }

    public function test_acceptance_keeps_the_exact_text_and_proof(): void
    {
        $this->accept()
            ->assertCreated()
            ->assertJsonPath('data.locale', 'kea')
            ->assertJsonPath('data.signer_name', 'Aua Djaló')
            ->assertJsonPath('data.current', true)
            ->assertJsonPath('data.channel', 'app-vendeur');

        $agreement = $this->shop->agreements()->first();
        $this->assertSame($this->shop->owner->phone, $agreement->phone);
        $this->assertSame(hash('sha256', $agreement->body), $agreement->body_sha256);
        $this->assertStringContainsString('12,5 %', $agreement->body);
        $this->assertNotNull($agreement->ip);

        // deuxième clic : pas de doublon
        $this->accept(['signer_name' => 'Autre'])->assertOk()->assertJsonPath('data.signer_name', 'Aua Djaló');
        $this->assertSame(1, $this->shop->agreements()->count());

        $this->getJson('/api/v1/seller/contract')->assertJsonPath('data.needs_acceptance', false);
        $this->getJson('/api/v1/seller/shop')->assertJsonPath('data.contract.version', config('kumpra.seller_contract.version'));
    }

    public function test_seller_downloads_a_pdf_copy_directly_or_by_signed_link(): void
    {
        $this->get('/api/v1/seller/contract/copy', ['Accept' => 'application/json'])->assertNotFound();
        $this->accept()->assertCreated();

        $res = $this->get('/api/v1/seller/contract/copy')->assertOk();
        $this->assertSame('application/pdf', $res->headers->get('Content-Type'));
        $this->assertStringStartsWith('%PDF', $res->getContent());
        $this->assertStringContainsString('attachment', $res->headers->get('Content-Disposition'));

        $url = $this->getJson('/api/v1/seller/contract/copy-link')->assertOk()->json('url');
        $this->app['auth']->forgetGuards();
        $this->assertStringStartsWith('%PDF', $this->get($url)->assertOk()->getContent());
        // lien modifié : refusé
        $this->get(preg_replace('/signature=[^&]+/', 'signature=abc', $url))->assertForbidden();
    }

    public function test_admin_needs_the_contract_to_approve_and_reads_it(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());
        $this->postJson("/api/v1/admin/shops/{$this->shop->id}/approve")
            ->assertUnprocessable()
            ->assertJsonValidationErrors('contract');
        $this->get("/api/v1/admin/shops/{$this->shop->id}/contract", ['Accept' => 'application/json'])->assertNotFound();

        Sanctum::actingAs($this->shop->owner);
        $this->accept()->assertCreated();

        Sanctum::actingAs(User::factory()->admin()->create());
        $this->getJson('/api/v1/admin/shops?status=pending')
            ->assertJsonPath('data.0.contract.signer_name', 'Aua Djaló')
            ->assertJsonPath('data.0.contract.current', true);
        $pdf = $this->get("/api/v1/admin/shops/{$this->shop->id}/contract")->assertOk();
        $this->assertStringStartsWith('%PDF', $pdf->getContent());

        $this->postJson("/api/v1/admin/shops/{$this->shop->id}/approve")->assertOk();
        $this->assertSame(ShopStatus::Verified, $this->shop->fresh()->status);
    }

    public function test_a_new_contract_version_must_be_accepted_again(): void
    {
        $this->accept()->assertCreated();
        config(['kumpra.seller_contract.version' => '2099-01']);

        $this->getJson('/api/v1/seller/shop')->assertJsonPath('data.contract.current', false);
        $this->assertFalse($this->shop->fresh()->hasCurrentAgreement());
    }

    public function test_other_users_cannot_open_the_admin_copy(): void
    {
        $this->accept()->assertCreated();
        $this->getJson("/api/v1/admin/shops/{$this->shop->id}/contract")->assertForbidden();
    }
}
