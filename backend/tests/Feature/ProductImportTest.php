<?php

namespace Tests\Feature;

use App\Enums\ProductStatus;
use App\Models\Category;
use App\Models\Product;
use App\Models\Shop;
use App\Models\User;
use App\Services\ProductImport;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ProductImportTest extends TestCase
{
    use RefreshDatabase;

    private Shop $shop;

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('public');
        Category::factory()->create(['slug' => 'telemoveis', 'name' => ['pt' => 'Telemóveis', 'kea' => 'Telemovel', 'fr' => 'Téléphones']]);
        Category::factory()->create(['slug' => 'moda', 'name' => ['pt' => 'Moda', 'kea' => 'Moda', 'fr' => 'Mode']]);
        $this->shop = Shop::factory()->verified()->create();
    }

    private function csv(string $content): UploadedFile
    {
        return UploadedFile::fake()->createWithContent('produtos.csv', $content);
    }

    private function png(): string
    {
        $img = imagecreatetruecolor(20, 20);
        ob_start();
        imagepng($img);

        return (string) ob_get_clean();
    }

    public function test_seller_imports_products_grouped_by_name_with_variants_and_photos(): void
    {
        Http::fake([
            'https://fotos.test/ok.png' => Http::response($this->png(), 200, ['Content-Type' => 'image/png']),
            '*' => Http::response('nope', 404),
        ]);
        Sanctum::actingAs($this->shop->owner);
        // séparateur « ; » d'Excel, BOM, montants avec espaces, catégorie par nom avec accents
        $file = $this->csv("\xEF\xBB\xBFNome;Categoria;Descrição;Cor;Preço;Preço antigo;Stock;Fotos\n"
            ."Tecno Spark 20;Telemóveis;Ecrã 6,6\";Preto;72 000;80 000;5;https://fotos.test/ok.png\n"
            ."Tecno Spark 20;telemoveis;;Azul;72000;;3;https://fotos.test/absent.png\n"
            ."Vestido;moda;Feito à mão;;12500;;4;\n");

        $this->postJson('/api/v1/seller/products/import', ['file' => $file, 'dry_run' => 1])
            ->assertOk()
            ->assertJson(['products' => 2, 'variants' => 3, 'photos' => 2, 'errors' => []])
            ->assertJsonPath('preview.0.price_from', 72000)
            ->assertJsonPath('preview.0.stock', 8);
        $this->assertSame(0, Product::count(), 'l\'aperçu n\'écrit rien');

        $file = $this->csv("\xEF\xBB\xBFNome;Categoria;Descrição;Cor;Preço;Preço antigo;Stock;Fotos\n"
            ."Tecno Spark 20;Telemóveis;Ecrã 6,6\";Preto;72 000;80 000;5;https://fotos.test/ok.png\n"
            ."Tecno Spark 20;telemoveis;;Azul;72000;;3;https://fotos.test/absent.png\n"
            ."Vestido;moda;Feito à mão;;12500;;4;\n");
        $response = $this->postJson('/api/v1/seller/products/import', ['file' => $file])
            ->assertCreated()
            ->assertJson(['created' => 2]);
        $this->assertCount(1, $response->json('warnings'));
        $this->assertStringContainsString('absent.png', $response->json('warnings.0'));

        $spark = Product::where('name', 'Tecno Spark 20')->firstOrFail();
        $this->assertSame(ProductStatus::PendingReview, $spark->status, 'un vendeur passe par la modération');
        $this->assertSame('Ecrã 6,6"', $spark->description);
        $this->assertSame([['cor' => 'Preto'], ['cor' => 'Azul']], $spark->variants->pluck('attributes')->all());
        $this->assertSame([80000, null], $spark->variants->pluck('compare_at_price')->all());
        $this->assertSame(1, $spark->images()->count());
        $this->assertSame($this->shop->id, $spark->shop_id);
    }

    public function test_any_error_creates_nothing_and_points_to_lines(): void
    {
        Sanctum::actingAs($this->shop->owner);
        $file = $this->csv("name,category,price,stock\nCapa,telemoveis,2500,10\nX,carros,abc,\nBom,moda,5000,2\n");

        $response = $this->postJson('/api/v1/seller/products/import', ['file' => $file])->assertStatus(422);
        $lines = collect($response->json('errors'))->pluck('line')->unique()->values()->all();
        $this->assertSame([3], $lines);
        $this->assertCount(4, $response->json('errors')); // nom trop court, catégorie, prix, stock
        $this->assertSame(0, Product::count());
    }

    public function test_missing_columns_are_reported(): void
    {
        Sanctum::actingAs($this->shop->owner);
        $this->postJson('/api/v1/seller/products/import', ['file' => $this->csv("nome;preco\nCapa;2500\n")])
            ->assertStatus(422)
            ->assertJsonPath('errors.0.line', 1)
            ->assertJsonPath('errors.0.message', 'Faltam colunas obrigatórias: category, stock.');
    }

    public function test_admin_import_publishes_directly_for_a_shop(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());
        $this->postJson("/api/v1/admin/shops/{$this->shop->id}/products/import", ['file' => $this->csv("nome;categoria;preco;stock\nCapa;telemoveis;2500;10\n")])
            ->assertCreated()
            ->assertJson(['created' => 1]);
        $product = Product::firstOrFail();
        $this->assertSame(ProductStatus::Active, $product->status);
        $this->assertNotNull($product->published_at);
    }

    public function test_template_opens_in_excel_and_imports_as_is(): void
    {
        Sanctum::actingAs($this->shop->owner);
        $template = $this->get('/api/v1/seller/products/import/template')
            ->assertOk()
            ->assertHeader('Content-Disposition', 'attachment; filename="kumpra-produtos.csv"')
            ->getContent();
        $this->assertStringStartsWith("\xEF\xBB\xBFnome;categoria", $template);

        Http::fake(['*' => Http::response('nope', 404)]);
        $this->postJson('/api/v1/seller/products/import', ['file' => $this->csv($template), 'dry_run' => 1])
            ->assertOk()
            ->assertJson(['products' => 2, 'variants' => 3]);
    }

    public function test_photo_urls_to_internal_addresses_are_refused(): void
    {
        $import = app(ProductImport::class);
        $this->assertFalse($import->publicUrl('http://127.0.0.1/admin'));
        $this->assertFalse($import->publicUrl('http://169.254.169.254/latest/meta-data'));
        $this->assertFalse($import->publicUrl('http://10.0.0.5/x.png'));
        $this->assertFalse($import->publicUrl('ftp://exemplo.com/x.png'));
        $this->assertTrue($import->publicUrl('https://8.8.8.8/x.png'));
    }

    public function test_unverified_shop_cannot_import(): void
    {
        $pending = Shop::factory()->create();
        Sanctum::actingAs($pending->owner);
        $this->postJson('/api/v1/seller/products/import', ['file' => $this->csv("nome;categoria;preco;stock\nCapa;moda;1;1\n")])->assertForbidden();
    }
}
