<?php

use App\Http\Controllers\Api\V1\OrangeMoneyController;
use Illuminate\Foundation\Http\Middleware\ValidateCsrfToken;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// page de paiement Orange Money simulée (ORANGE_MONEY_DRIVER=fake, hors production)
Route::get('/simulador/orange-money/{token}', [OrangeMoneyController::class, 'simulator']);
Route::post('/simulador/orange-money/{token}', [OrangeMoneyController::class, 'simulate'])
    ->withoutMiddleware(ValidateCsrfToken::class);
