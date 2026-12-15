<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Preuve de livraison : code à 4 chiffres donné au client (SMS « en route » et app),
 * que le livreur saisit à la remise du colis. Le résultat aide l'admin en cas de litige.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('deliveries', function (Blueprint $table) {
            $table->string('delivery_code', 4)->nullable()->after('failure_reason');
            // null : livrée sans code saisi ; true/false : code saisi juste ou faux
            $table->boolean('code_confirmed')->nullable()->after('delivery_code');
        });
    }

    public function down(): void
    {
        Schema::table('deliveries', function (Blueprint $table) {
            $table->dropColumn(['delivery_code', 'code_confirmed']);
        });
    }
};
