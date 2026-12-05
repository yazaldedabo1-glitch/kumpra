<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('orders', function (Blueprint $table) {
            $table->id();
            $table->string('reference', 20)->unique(); // ex. KP-7F3K9Q, communiquée au client par SMS
            $table->foreignId('user_id')->constrained()->restrictOnDelete();
            $table->foreignId('address_id')->nullable()->constrained()->nullOnDelete();
            // copie de l'adresse au moment de la commande (l'adresse peut changer ensuite)
            $table->string('delivery_neighborhood');
            $table->text('delivery_landmark');
            $table->decimal('delivery_latitude', 10, 7);
            $table->decimal('delivery_longitude', 10, 7);
            $table->string('delivery_phone', 20);
            $table->string('status', 20)->default('pending')->index();
            $table->string('payment_method', 20);
            $table->unsignedInteger('subtotal'); // XOF
            $table->unsignedInteger('delivery_fee')->default(0);
            $table->unsignedInteger('total');
            $table->text('notes')->nullable();
            $table->timestamp('cancelled_at')->nullable();
            $table->timestamps();
        });

        Schema::create('payouts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('shop_id')->constrained()->restrictOnDelete();
            $table->date('period_start');
            $table->date('period_end');
            $table->unsignedInteger('gross_amount'); // ventes encaissées
            $table->unsignedInteger('commission_amount');
            $table->unsignedInteger('net_amount'); // reversé au vendeur
            $table->string('status', 20)->default('pending')->index();
            $table->string('method', 20)->nullable(); // cash, orange_money…
            $table->string('reference')->nullable();
            $table->timestamp('paid_at')->nullable();
            $table->timestamps();
        });

        // une ligne par article ; le shop_id permet de découper la commande par vendeur
        Schema::create('order_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained()->cascadeOnDelete();
            $table->foreignId('shop_id')->constrained()->restrictOnDelete();
            $table->foreignId('product_variant_id')->nullable()->constrained()->nullOnDelete();
            $table->string('product_name'); // copie au moment de l'achat
            $table->json('variant_attributes')->nullable();
            $table->unsignedInteger('unit_price'); // XOF
            $table->unsignedSmallInteger('quantity');
            $table->unsignedInteger('line_total');
            $table->unsignedInteger('commission_amount')->default(0);
            $table->string('status', 20)->default('pending');
            $table->foreignId('payout_id')->nullable()->constrained()->nullOnDelete();
            $table->timestamps();
            $table->index(['shop_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('order_items');
        Schema::dropIfExists('payouts');
        Schema::dropIfExists('orders');
    }
};
