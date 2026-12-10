<?php

namespace Tests\Feature;

use App\Models\Banner;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BannersTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_list_only_shows_live_banners_in_order(): void
    {
        Banner::create(['title' => 'Segunda', 'position' => 2]);
        Banner::create(['title' => 'Primeira', 'position' => 1, 'link_type' => 'category', 'link_value' => 'moda']);
        Banner::create(['title' => 'Desativada', 'is_active' => false]);
        Banner::create(['title' => 'Terminada', 'ends_at' => now()->subDay()]);
        Banner::create(['title' => 'Futura', 'starts_at' => now()->addDay()]);

        $this->getJson('/api/v1/banners')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.title', 'Primeira')
            ->assertJsonPath('data.0.link_type', 'category')
            ->assertJsonPath('data.0.link_value', 'moda')
            ->assertJsonPath('data.0.image_url', null)
            ->assertJsonPath('data.1.title', 'Segunda');
    }

    public function test_admin_creates_updates_and_deletes_a_banner_with_compressed_image(): void
    {
        Storage::fake('public');
        Sanctum::actingAs(User::factory()->admin()->create());

        $id = $this->post('/api/v1/admin/banners', [
            'title' => 'Promo telemóveis',
            'subtitle' => 'Até -20 %',
            'cta' => 'Ver',
            'color' => '#E85D04',
            'link_type' => 'search',
            'link_value' => 'samsung',
            'image' => UploadedFile::fake()->image('promo.jpg', 2400, 1200),
        ], ['Accept' => 'application/json'])
            ->assertCreated()
            ->assertJsonPath('data.title', 'Promo telemóveis')
            ->json('data.id');

        $path = Banner::find($id)->image_path;
        $this->assertStringEndsWith('.webp', $path);
        Storage::disk('public')->assertExists($path);
        [$width] = getimagesizefromstring(Storage::disk('public')->get($path));
        $this->assertLessThanOrEqual(1200, $width);

        $this->post("/api/v1/admin/banners/{$id}", ['is_active' => '0', 'remove_image' => '1'], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('data.is_active', false)
            ->assertJsonPath('data.image_url', null);
        Storage::disk('public')->assertMissing($path);

        // formulaire web : dates vides ou seulement une date de fin
        $this->post("/api/v1/admin/banners/{$id}", ['starts_at' => '', 'ends_at' => '2030-01-31'], ['Accept' => 'application/json'])
            ->assertOk();
        $this->assertSame('2030-01-31 23:59:59', Banner::find($id)->ends_at->format('Y-m-d H:i:s'));
        $this->post("/api/v1/admin/banners/{$id}", ['starts_at' => '2030-02-01', 'ends_at' => '2030-01-31'], ['Accept' => 'application/json'])
            ->assertUnprocessable()->assertJsonValidationErrors('ends_at');

        $this->getJson('/api/v1/admin/banners')->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/banners')->assertJsonCount(0, 'data');

        $this->deleteJson("/api/v1/admin/banners/{$id}")->assertNoContent();
        $this->assertDatabaseCount('banners', 0);
    }

    public function test_validation_and_access(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());
        $this->postJson('/api/v1/admin/banners', ['title' => 'X', 'link_type' => 'product', 'color' => 'red'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['title', 'link_value', 'color']);

        Sanctum::actingAs(User::factory()->create());
        $this->postJson('/api/v1/admin/banners', ['title' => 'Promo'])->assertForbidden();
    }
}
