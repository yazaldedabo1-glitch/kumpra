<?php

namespace Database\Seeders;

use App\Enums\ProductStatus;
use App\Enums\ShopStatus;
use App\Enums\UserRole;
use App\Models\Banner;
use App\Models\Category;
use App\Models\Shop;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

/**
 * Données d'exemple pour essayer toute la chaîne (staging, démo) : jamais en production.
 * Comptes (connexion par code, envoyé dans les logs avec SMS_DRIVER=log) :
 *   admin +245955000001 · vendeurs +245955000101 à 104 · livreur +245955000201 · client +245955123456
 */
class DemoSeeder extends Seeder
{
    public function run(): void
    {
        if (app()->isProduction()) {
            throw new \RuntimeException('DemoSeeder : jamais en production.');
        }

        $this->call(CategorySeeder::class);

        $user = fn (string $phone, string $name, UserRole $role) => User::updateOrCreate(
            ['phone' => $phone],
            ['name' => $name, 'role' => $role, 'is_active' => true, 'phone_verified_at' => now(), 'locale' => 'pt'],
        );

        $admin = $user('+245955000001', 'Admin Kumpra', UserRole::Admin);
        $user('+245955000201', 'Braima Djaló', UserRole::Courier);
        $user('+245955123456', 'Aissatu Baldé', UserRole::Customer);

        $catalog = [
            ['+245955000101', 'Loja Djassi', 'Bandim', 'Telemóveis e acessórios com garantia.', [
                ['telemoveis-smartphones', 'Samsung Galaxy A15 · 128 GB', 'Ecrã 6,5", bateria 5000 mAh, dual SIM. Garantia de 6 meses.', [[['cor' => 'Preto'], 95000, 4], [['cor' => 'Azul'], 95000, 2]]],
                ['telemoveis-smartphones', 'Tecno Spark 20', '128 GB, câmara 50 MP, carregador incluído.', [[['cor' => 'Preto'], 72000, 6]]],
                ['telemoveis-acessorios', 'Capa silicone + película', 'Para Samsung A15 e Tecno Spark 20.', [[['modelo' => 'A15'], 2500, 20], [['modelo' => 'Spark 20'], 2500, 15]]],
            ]],
            ['+245955000102', 'Mindjer Moda', 'Pluba', 'Roupa feita em Bissau.', [
                ['moda-mulher', 'Vestido pano di pinti', 'Tecido tradicional tecido à mão em Bissau.', [[['tamanho' => 'M'], 12500, 5], [['tamanho' => 'L'], 13500, 2]]],
                ['moda-homem', 'Camisa wax homem', 'Algodão, manga curta.', [[['tamanho' => 'L'], 8000, 4]]],
            ]],
            ['+245955000103', 'Bonita Beleza', 'Cuntum', 'Cosméticos naturais.', [
                ['cosmeticos-pele', 'Creme corporal karité', 'Manteiga de karité pura, 250 ml.', [[[], 3500, 25]]],
            ]],
            ['+245955000104', 'Casa Fidjus', 'Bissau Velho', 'Eletrodomésticos para a casa.', [
                ['eletrodomesticos-casa', 'Ventoinha de pé 40 cm', '3 velocidades, silenciosa. Funciona com gerador.', [[['cor' => 'Branca'], 18000, 7]]],
            ]],
        ];

        foreach ($catalog as [$phone, $shopName, $hood, $about, $products]) {
            $owner = $user($phone, 'Dono '.$shopName, UserRole::Seller);
            $shop = Shop::updateOrCreate(['slug' => Str::slug($shopName)], [
                'user_id' => $owner->id,
                'name' => $shopName,
                'description' => $about,
                'phone' => $phone,
                'whatsapp' => $phone,
                'neighborhood' => $hood,
                'status' => ShopStatus::Verified,
                'verified_at' => now(),
                'verified_by' => $admin->id,
            ]);

            foreach ($products as [$categorySlug, $name, $description, $variants]) {
                $product = $shop->products()->updateOrCreate(['slug' => Str::slug($name)], [
                    'category_id' => Category::where('slug', $categorySlug)->value('id'),
                    'name' => $name,
                    'description' => $description,
                    'status' => ProductStatus::Active,
                    'published_at' => now(),
                ]);
                foreach ($variants as $i => [$attributes, $price, $stock]) {
                    $product->variants()->updateOrCreate(['sku' => Str::upper(Str::slug($name)).'-'.$i], [
                        'attributes' => $attributes,
                        'price' => $price,
                        'stock' => $stock,
                        'is_default' => $i === 0,
                    ]);
                }
            }
        }

        // bannières de l'accueil (promotions d'exemple)
        foreach ([
            ['Telemóveis em promoção', 'Smartphones com garantia, entrega em Bissau', 'Ver ofertas', '#0F6B4F', 'category', 'telemoveis'],
            ['Moda feita em Bissau', 'Pano di pinti e wax', 'Descobrir', '#B5179E', 'category', 'moda'],
            ['Pague na entrega', 'Em dinheiro ou Orange Money', null, '#E85D04', 'none', null],
        ] as $position => [$title, $subtitle, $cta, $color, $linkType, $linkValue]) {
            Banner::updateOrCreate(['title' => $title], compact('subtitle', 'cta', 'color', 'position') + ['link_type' => $linkType, 'link_value' => $linkValue]);
        }
    }
}
