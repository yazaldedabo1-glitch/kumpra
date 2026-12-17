<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Contrat vendeur accepté (case cochée + validation) : preuve de la signature électronique.
 * Une ligne par version acceptée ; le texte exact lu est gardé tel quel.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('seller_agreements', function (Blueprint $table) {
            $table->id();
            $table->foreignId('shop_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('version', 20);
            $table->string('locale', 5); // langue lue : pt, kea ou fr
            $table->string('signer_name', 120); // nom saisi par le vendeur
            $table->string('phone', 30); // numéro du compte au moment de l'acceptation
            $table->longText('body'); // texte exact présenté (commission comprise)
            $table->char('body_sha256', 64);
            $table->string('ip', 45)->nullable();
            $table->string('user_agent', 255)->nullable();
            $table->string('channel', 20)->nullable(); // app-vendeur, web
            $table->timestamp('accepted_at');
            $table->timestamps();

            $table->unique(['shop_id', 'version']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('seller_agreements');
    }
};
