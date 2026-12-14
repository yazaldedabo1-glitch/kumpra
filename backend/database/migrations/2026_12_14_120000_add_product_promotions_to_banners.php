<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Bannière créée automatiquement quand un vendeur lance une promotion : une par produit,
     * le texte (nom, prix, remise) est composé à l'affichage, dans la langue du client.
     */
    public function up(): void
    {
        Schema::table('banners', function (Blueprint $table) {
            $table->foreignId('product_id')->nullable()->unique()->after('id')->constrained()->cascadeOnDelete();
            $table->unsignedTinyInteger('discount_percent')->nullable()->after('product_id');
        });
    }

    public function down(): void
    {
        Schema::table('banners', function (Blueprint $table) {
            $table->dropConstrainedForeignId('product_id');
            $table->dropColumn('discount_percent');
        });
    }
};
