<?php

namespace Tests\Feature;

use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Shop;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ProductImagesTest extends TestCase
{
    use RefreshDatabase;

    private Product $product;

    protected function setUp(): void
    {
        parent::setUp();

        Storage::fake('public');
        $this->product = Product::factory()->for(Shop::factory()->verified()->create())->create();
        ProductVariant::factory()->for($this->product)->create();
        Sanctum::actingAs($this->product->shop->owner);
    }

    private function upload(int $width = 3000, int $height = 2000): TestResponse
    {
        return $this->post("/api/v1/seller/products/{$this->product->id}/images", [
            'image' => UploadedFile::fake()->image('photo.jpg', $width, $height),
        ], ['Accept' => 'application/json']);
    }

    public function test_photo_is_resized_and_converted_to_webp_with_thumbnail(): void
    {
        $response = $this->upload()->assertCreated();

        $image = $this->product->images()->first();
        $this->assertStringEndsWith('.webp', $image->path);
        $this->assertSame([1200, 800], [$image->width, $image->height]);
        Storage::disk('public')->assertExists($image->path);
        Storage::disk('public')->assertExists(str_replace('.webp', '_thumb.webp', $image->path));

        [$w, $h] = getimagesizefromstring(Storage::disk('public')->get(str_replace('.webp', '_thumb.webp', $image->path)));
        $this->assertSame([400, 400], [$w, $h]);
        $response->assertJsonPath('data.images.0.width', 1200);
        $this->assertStringContainsString('_thumb.webp', $response->json('data.images.0.thumb_url'));
    }

    public function test_small_photo_is_not_enlarged(): void
    {
        $this->upload(600, 400)->assertCreated();

        $this->assertSame(600, $this->product->images()->first()->width);
    }

    public function test_non_image_is_rejected(): void
    {
        $this->post("/api/v1/seller/products/{$this->product->id}/images", [
            'image' => UploadedFile::fake()->create('doc.pdf', 100, 'application/pdf'),
        ], ['Accept' => 'application/json'])->assertJsonValidationErrors('image');
    }

    public function test_photo_count_is_limited(): void
    {
        config(['kumpra.images.max_per_product' => 2]);
        $this->upload(100, 100)->assertCreated();
        $this->upload(100, 100)->assertCreated();

        $this->upload(100, 100)->assertUnprocessable();
    }

    public function test_photos_are_reordered_and_deleted_with_files(): void
    {
        $this->upload(100, 100);
        $this->upload(100, 100);
        [$first, $second] = $this->product->images()->get();

        $this->putJson("/api/v1/seller/products/{$this->product->id}/images/order", ['order' => [$second->id, $first->id]])
            ->assertOk()
            ->assertJsonPath('data.images.0.id', $second->id);

        $this->deleteJson("/api/v1/seller/products/{$this->product->id}/images/{$second->id}")
            ->assertOk()
            ->assertJsonCount(1, 'data.images');
        Storage::disk('public')->assertMissing($second->path);
    }

    public function test_cannot_add_photos_to_another_shops_product(): void
    {
        Sanctum::actingAs(Shop::factory()->verified()->create()->owner);

        $this->upload(100, 100)->assertNotFound();
    }

    public function test_photo_url_follows_the_request_address_not_app_url(): void
    {
        // Serveur de test : APP_URL en https alors que seul http répond.
        config(['app.url' => 'https://api.exemple.test']);

        $response = $this->post('http://api.exemple.test/api/v1/seller/products/'.$this->product->id.'/images', [
            'image' => UploadedFile::fake()->image('photo.jpg', 800, 600),
        ], ['Accept' => 'application/json'])->assertCreated();

        $this->assertStringStartsWith('http://api.exemple.test/storage/products/', $response->json('data.images.0.url'));
        $this->assertStringStartsWith('http://api.exemple.test/storage/products/', $response->json('data.images.0.thumb_url'));
    }

    public function test_photo_url_stays_http_even_when_production_forces_https_links(): void
    {
        // En production, AppServiceProvider appelle URL::forceHttps() : les photos ne doivent pas en dépendre.
        config(['app.url' => 'https://api.exemple.test']);
        URL::forceHttps();

        $response = $this->post('http://api.exemple.test/api/v1/seller/products/'.$this->product->id.'/images', [
            'image' => UploadedFile::fake()->image('photo.jpg', 800, 600),
        ], ['Accept' => 'application/json'])->assertCreated();

        $this->assertStringStartsWith('http://api.exemple.test/storage/products/', $response->json('data.images.0.url'));
        $this->assertStringStartsWith('http://api.exemple.test/storage/products/', $response->json('data.images.0.thumb_url'));
    }
}
