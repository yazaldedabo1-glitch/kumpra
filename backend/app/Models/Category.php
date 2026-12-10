<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Category extends Model
{
    use HasFactory;

    /** Icônes dessinées connues du site et des apps (l'admin en choisit une). */
    public const ICONS = ['phone', 'moda', 'beleza', 'casa', 'cozinha', 'comida', 'bebe', 'desporto', 'informatica', 'ferramentas', 'livros', 'auto', 'saude', 'presentes', 'outros'];

    protected $fillable = [
        'parent_id',
        'name',
        'slug',
        'icon',
        'position',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'name' => 'array',
            'is_active' => 'boolean',
        ];
    }

    public function parent(): BelongsTo
    {
        return $this->belongsTo(Category::class, 'parent_id');
    }

    public function children(): HasMany
    {
        return $this->hasMany(Category::class, 'parent_id');
    }

    public function products(): HasMany
    {
        return $this->hasMany(Product::class);
    }

    /** Nom traduit, avec repli sur le portugais. */
    public function localizedName(?string $locale = null): string
    {
        $locale ??= app()->getLocale();

        return $this->name[$locale] ?? $this->name['pt'] ?? (string) collect($this->name)->first();
    }

    /** Identifiants de la catégorie et de toutes ses sous-catégories. */
    public function descendantIds(): array
    {
        $byParent = static::query()->get(['id', 'parent_id'])->groupBy('parent_id');
        $ids = [];
        $stack = [$this->id];

        while ($stack) {
            $id = array_pop($stack);
            $ids[] = $id;
            foreach ($byParent->get($id, []) as $child) {
                $stack[] = $child->id;
            }
        }

        return $ids;
    }
}
