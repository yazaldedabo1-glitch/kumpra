<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Enums\ReviewStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\ReviewResource;
use App\Models\Review;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\Rule;

/** Dashboard admin : modération des avis (masquer un avis injurieux ou hors sujet). */
class ReviewController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $request->validate(['status' => ['nullable', Rule::enum(ReviewStatus::class)], 'max_rating' => ['nullable', 'integer', 'between:1,5']]);

        return ReviewResource::collection(
            Review::with(['author', 'product'])
                ->when($request->status, fn ($q, $status) => $q->where('status', $status))
                ->when($request->max_rating, fn ($q, $max) => $q->where('rating', '<=', $max))
                ->latest('id')
                ->paginate(20)
        );
    }

    public function hide(Review $review): ReviewResource
    {
        $review->update(['status' => ReviewStatus::Hidden]);

        return new ReviewResource($review->load(['author', 'product']));
    }

    public function publish(Review $review): ReviewResource
    {
        $review->update(['status' => ReviewStatus::Published]);

        return new ReviewResource($review->load(['author', 'product']));
    }
}
