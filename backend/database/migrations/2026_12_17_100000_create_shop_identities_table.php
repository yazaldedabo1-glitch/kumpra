<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Dossier d'identité du vendeur : pièce (carte d'identité recto verso ou passeport)
 * et selfie vidéo de 3 secondes. Les fichiers sont sur un disque privé, jamais publics.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('shop_identities', function (Blueprint $table) {
            $table->id();
            $table->foreignId('shop_id')->unique()->constrained()->cascadeOnDelete();
            $table->string('document_type', 20)->nullable(); // national_id ou passport
            $table->string('document_number', 40)->nullable();
            $table->string('front_path')->nullable(); // recto, ou page photo du passeport
            $table->string('back_path')->nullable(); // verso (carte d'identité seulement)
            $table->string('selfie_path')->nullable(); // vidéo de 3 s : le vendeur dit « 1, 2, 3 »
            $table->string('selfie_mime', 60)->nullable();
            $table->timestamp('submitted_at')->nullable(); // dossier complet depuis
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('shop_identities');
    }
};
