<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\BannerResource;
use App\Models\Banner;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/** Bannières de l'accueil (promotions en cours), pour l'app client. */
class BannerController extends Controller
{
    public function index(): AnonymousResourceCollection
    {
        return BannerResource::collection(Banner::live()->with(['product.variants', 'product.images', 'product.shop'])->orderBy('position')->latest('id')->limit(10)->get());
    }
}
