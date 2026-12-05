<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('shops', function (Blueprint $table) {
            $table->string('status_reason')->nullable()->after('status'); // motif du refus ou de la suspension
            $table->unique('user_id'); // une boutique par vendeur pour le MVP
        });
    }

    public function down(): void
    {
        Schema::table('shops', function (Blueprint $table) {
            $table->dropUnique(['user_id']);
            $table->dropColumn('status_reason');
        });
    }
};
