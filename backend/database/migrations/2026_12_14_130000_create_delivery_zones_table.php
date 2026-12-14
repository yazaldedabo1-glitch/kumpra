<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Délais de livraison par quartier, réglés par l'admin :
     * - min/max : de la commande à la porte du client (affiché sur la fiche produit et au paiement) ;
     * - ride : trajet à moto une fois le colis récupéré (« o estafeta chega em ~X min »).
     * Chaque commande garde sa fenêtre d'arrivée estimée (eta_from / eta_to).
     */
    public function up(): void
    {
        Schema::create('delivery_zones', function (Blueprint $table) {
            $table->id();
            $table->string('neighborhood', 120)->unique();
            $table->unsignedSmallInteger('min_minutes');
            $table->unsignedSmallInteger('max_minutes');
            $table->unsignedSmallInteger('ride_minutes')->default(30);
            $table->unsignedSmallInteger('position')->default(0);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        // quartiers proposés par l'app client, avec des délais de départ que l'admin ajustera
        $zones = [
            ['Bissau Velho', 45, 120, 15], ['Bandim', 60, 120, 20], ['Pluba', 60, 150, 25], ['Cuntum', 60, 150, 25],
            ['Bairro Militar', 60, 150, 25], ['Bairro de Ajuda', 60, 150, 25], ['Missirá', 60, 150, 20],
            ['Reno', 90, 180, 30], ['Plack', 90, 180, 30], ['Antula', 90, 180, 35],
        ];
        $now = now();
        DB::table('delivery_zones')->insert(array_map(fn ($z, $i) => [
            'neighborhood' => $z[0], 'min_minutes' => $z[1], 'max_minutes' => $z[2], 'ride_minutes' => $z[3],
            'position' => $i, 'is_active' => true, 'created_at' => $now, 'updated_at' => $now,
        ], $zones, array_keys($zones)));

        Schema::table('orders', function (Blueprint $table) {
            $table->timestamp('eta_from')->nullable()->after('delivery_fee');
            $table->timestamp('eta_to')->nullable()->after('eta_from');
        });
    }

    public function down(): void
    {
        Schema::table('orders', fn (Blueprint $table) => $table->dropColumn(['eta_from', 'eta_to']));
        Schema::dropIfExists('delivery_zones');
    }
};
