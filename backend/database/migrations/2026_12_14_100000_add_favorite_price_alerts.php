<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Alertes de prix sur les favoris : le client peut les couper (activées par défaut),
     * et chaque favori garde le prix de référence (prix au moment de l'ajout ou de la dernière alerte).
     */
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->boolean('notify_favorites')->default(true)->after('locale');
        });
        Schema::table('favorites', function (Blueprint $table) {
            $table->unsignedInteger('alert_price')->nullable()->after('product_id');
        });
    }

    public function down(): void
    {
        Schema::table('favorites', fn (Blueprint $table) => $table->dropColumn('alert_price'));
        Schema::table('users', fn (Blueprint $table) => $table->dropColumn('notify_favorites'));
    }
};
