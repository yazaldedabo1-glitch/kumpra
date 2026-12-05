<?php

namespace Database\Factories;

use App\Models\Product;
use App\Models\ProductVariant;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<ProductVariant>
 */
class ProductVariantFactory extends Factory
{
    public function definition(): array
    {
        return [
            'product_id' => Product::factory(),
            'attributes' => null,
            'price' => fake()->numberBetween(1, 500) * 500, // XOF
            'stock' => fake()->numberBetween(0, 50),
            'is_default' => true,
        ];
    }
}
