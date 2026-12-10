<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;

/** Catégories de lancement du MVP (noms en kriol à faire relire). */
class CategorySeeder extends Seeder
{
    public function run(): void
    {
        $tree = [
            ['telemoveis', 'phone', ['pt' => 'Telemóveis e acessórios', 'kea' => 'Telefoni ku akisoriu', 'fr' => 'Téléphones et accessoires'], [
                ['telemoveis-smartphones', ['pt' => 'Smartphones', 'kea' => 'Smartphone', 'fr' => 'Smartphones']],
                ['telemoveis-acessorios', ['pt' => 'Acessórios', 'kea' => 'Akisoriu', 'fr' => 'Accessoires']],
            ]],
            ['moda', 'moda', ['pt' => 'Moda', 'kea' => 'Ropa', 'fr' => 'Mode'], [
                ['moda-mulher', ['pt' => 'Mulher', 'kea' => 'Mindjer', 'fr' => 'Femme']],
                ['moda-homem', ['pt' => 'Homem', 'kea' => 'Omi', 'fr' => 'Homme']],
                ['moda-crianca', ['pt' => 'Criança', 'kea' => 'Mininu', 'fr' => 'Enfant']],
            ]],
            ['cosmeticos', 'beleza', ['pt' => 'Cosméticos e beleza', 'kea' => 'Kosmetiku', 'fr' => 'Cosmétiques et beauté'], [
                ['cosmeticos-pele', ['pt' => 'Cuidados de pele', 'kea' => 'Kuidadu di kuru', 'fr' => 'Soins de la peau']],
                ['cosmeticos-cabelo', ['pt' => 'Cabelo', 'kea' => 'Kabelu', 'fr' => 'Cheveux']],
                ['cosmeticos-perfumes', ['pt' => 'Perfumes', 'kea' => 'Perfumi', 'fr' => 'Parfums']],
            ]],
            ['eletrodomesticos', 'casa', ['pt' => 'Eletrodomésticos', 'kea' => 'Eletrodomestiku', 'fr' => 'Électroménager'], [
                ['eletrodomesticos-casa', ['pt' => 'Ventoinhas e climatização', 'kea' => 'Ventoinha', 'fr' => 'Ventilateurs et climatisation']],
                ['eletrodomesticos-cozinha', ['pt' => 'Cozinha', 'kea' => 'Kusinha', 'fr' => 'Cuisine']],
                ['eletrodomesticos-tv-som', ['pt' => 'TV e som', 'kea' => 'TV ku son', 'fr' => 'TV et son']],
            ]],
        ];

        foreach ($tree as $position => [$slug, $icon, $name, $children]) {
            $parent = Category::updateOrCreate(['slug' => $slug], ['name' => $name, 'icon' => $icon, 'position' => $position]);

            foreach ($children as $childPosition => [$childSlug, $childName]) {
                Category::updateOrCreate(['slug' => $childSlug], [
                    'name' => $childName,
                    'parent_id' => $parent->id,
                    'position' => $childPosition,
                ]);
            }
        }
    }
}
