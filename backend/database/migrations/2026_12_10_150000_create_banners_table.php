<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /** Bannières publicitaires de l'accueil (promotions), gérées par l'admin. */
    public function up(): void
    {
        Schema::create('banners', function (Blueprint $table) {
            $table->id();
            $table->string('title', 80);
            $table->string('subtitle', 140)->nullable();
            $table->string('cta', 30)->nullable(); // texte du bouton, ex. « Comprar »
            $table->string('color', 7)->default('#0F6B4F'); // fond si pas d'image (léger pour le réseau)
            $table->string('image_path')->nullable();
            $table->string('link_type', 12)->default('none'); // none, category, product, search
            $table->string('link_value', 120)->nullable();
            $table->unsignedSmallInteger('position')->default(0);
            $table->boolean('is_active')->default(true);
            $table->timestamp('starts_at')->nullable();
            $table->timestamp('ends_at')->nullable();
            $table->timestamps();
            $table->index(['is_active', 'position']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('banners');
    }
};
