<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Suggestions de produits :
     * - product_events : ce que fait un client (produit vu, recherche, ajout au panier), connecté ou non
     *   (visitor_id : identifiant anonyme du cookie de la vitrine ou de l'app) ; gardé RECOMMENDATIONS_KEEP_DAYS jours ;
     * - product_similarities : produits proches appris chaque heure à partir de ces gestes, des favoris et des achats.
     */
    public function up(): void
    {
        Schema::create('product_events', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->cascadeOnDelete();
            $table->string('visitor_id', 36)->nullable();
            $table->string('type', 10); // view, search, cart
            $table->foreignId('product_id')->nullable()->constrained()->cascadeOnDelete();
            $table->string('query', 100)->nullable(); // texte recherché
            $table->timestamp('created_at')->index();
            $table->index(['user_id', 'created_at']);
            $table->index(['visitor_id', 'created_at']);
        });

        Schema::create('product_similarities', function (Blueprint $table) {
            $table->foreignId('product_id')->constrained()->cascadeOnDelete();
            $table->foreignId('similar_product_id')->constrained('products')->cascadeOnDelete();
            $table->float('score');
            $table->primary(['product_id', 'similar_product_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('product_similarities');
        Schema::dropIfExists('product_events');
    }
};
