<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\CategoryResource;
use App\Models\Category;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

/** Dashboard admin : gestion des catégories (noms en pt, kriol et fr). */
class CategoryController extends Controller
{
    public function index(): AnonymousResourceCollection
    {
        return CategoryResource::collection(Category::orderBy('parent_id')->orderBy('position')->get());
    }

    public function store(Request $request): JsonResponse
    {
        $data = $this->validated($request, null);
        $data['slug'] ??= $this->uniqueSlug($data['name']['pt']);

        return (new CategoryResource(Category::create($data)))->response()->setStatusCode(201);
    }

    public function update(Request $request, Category $category): CategoryResource
    {
        $data = $this->validated($request, $category);
        abort_if(isset($data['parent_id']) && in_array($data['parent_id'], $category->descendantIds()), 422, __('catalog.category_cycle'));

        $category->update($data);

        return new CategoryResource($category);
    }

    public function destroy(Category $category): Response
    {
        abort_if($category->products()->withTrashed()->exists() || $category->children()->exists(), 409, __('catalog.category_not_empty'));
        $category->delete();

        return response()->noContent();
    }

    private function validated(Request $request, ?Category $category): array
    {
        $required = $category ? 'sometimes' : 'required';

        return $request->validate([
            'name' => [$required, 'array'],
            'name.pt' => [$required, 'string', 'max:100'],
            'name.kea' => ['nullable', 'string', 'max:100'],
            'name.fr' => ['nullable', 'string', 'max:100'],
            'slug' => ['sometimes', 'string', 'alpha_dash', 'max:100', Rule::unique('categories')->ignore($category)],
            'parent_id' => ['nullable', 'integer', 'exists:categories,id'],
            'icon' => ['nullable', 'string', 'max:50'],
            'position' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
        ]);
    }

    private function uniqueSlug(string $name): string
    {
        $base = Str::slug($name) ?: 'categoria';
        $slug = $base;
        $i = 2;

        while (Category::where('slug', $slug)->exists()) {
            $slug = $base.'-'.$i++;
        }

        return $slug;
    }
}
