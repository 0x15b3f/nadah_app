<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $t) {
            $t->string('phone')->nullable()->unique()->after('email');
            $t->timestamp('ad_free_until')->nullable();
        });
        Schema::table('users', function (Blueprint $t) {
            $t->string('email')->nullable()->change(); // owners sign in with phone
        });

        Schema::create('vehicle_types', function (Blueprint $t) {
            $t->id();
            $t->string('slug')->unique(); // car|motorcycle|truck|microbus|bus|tuktuk
            $t->string('name_ar');
            $t->string('icon')->nullable();
            $t->timestamps();
        });

        Schema::create('reasons', function (Blueprint $t) {
            $t->id();
            $t->string('key')->unique(); // blocking, flat_tire, lights_on, window_open, door_open, accident, left_item, other
            $t->string('label_ar');
            $t->string('message_to_owner_ar');
            $t->string('urgency')->default('normal'); // normal|high
            $t->unsignedSmallInteger('sort_order')->default(0);
            $t->timestamps();
        });

        Schema::create('reason_vehicle_type', function (Blueprint $t) {
            $t->foreignId('reason_id')->constrained()->cascadeOnDelete();
            $t->foreignId('vehicle_type_id')->constrained()->cascadeOnDelete();
            $t->primary(['reason_id', 'vehicle_type_id']);
        });

        Schema::create('vehicles', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->foreignId('vehicle_type_id')->constrained();
            $t->string('plate_text')->nullable();
            $t->string('make')->nullable();
            $t->string('model')->nullable();
            $t->unsignedSmallInteger('year')->nullable();
            $t->string('color')->nullable();
            $t->string('display_name')->nullable();
            $t->string('photo_path')->nullable();
            $t->string('visitor_note', 80)->nullable();
            $t->timestamp('parked_at')->nullable();
            $t->string('parked_source')->nullable(); // owner|auto
            $t->boolean('show_plate_prefix')->default(false);
            $t->boolean('show_model')->default(false);
            $t->boolean('active')->default(true);
            $t->timestamps();
        });

        Schema::create('stickers', function (Blueprint $t) {
            $t->id();
            $t->foreignId('vehicle_id')->nullable()->constrained()->nullOnDelete();
            $t->string('public_code', 16)->unique();
            $t->string('status')->default('unassigned'); // unassigned|active|disabled
            $t->unsignedBigInteger('order_id')->nullable();
            $t->unsignedBigInteger('sponsor_campaign_id')->nullable();
            $t->timestamp('activated_at')->nullable();
            $t->timestamps();
        });

        Schema::create('alerts', function (Blueprint $t) {
            $t->id();
            $t->foreignId('sticker_id')->constrained();
            $t->foreignId('reason_id')->constrained();
            $t->string('note', 200)->nullable();
            $t->string('visitor_token_hash', 64)->index();
            $t->string('scanner_ip_hash', 64)->nullable()->index();
            $t->string('device_hash', 64)->nullable();
            $t->string('status')->default('pending'); // pending|acknowledged|escalated|expired
            $t->json('vehicle_snapshot');
            $t->text('visitor_whatsapp_enc')->nullable(); // encrypted, never exposed to owner
            $t->timestamp('visitor_opt_in_at')->nullable();
            $t->timestamp('whatsapp_window_until')->nullable(); // set when visitor messages Nadah's business chat
            $t->string('whatsapp_ref', 12)->nullable()->unique(); // code the visitor sends to the Nadah business chat
            $t->timestamp('escalate_at');
            $t->timestamp('acknowledged_at')->nullable();
            $t->timestamps();
        });

        Schema::create('alert_messages', function (Blueprint $t) {
            $t->id();
            $t->foreignId('alert_id')->constrained()->cascadeOnDelete();
            $t->string('direction'); // visitor|owner|system
            $t->string('channel');   // web|whatsapp|app
            $t->string('reply_key')->nullable(); // coming_now|five_min|not_here|thanks
            $t->string('body', 500);
            $t->timestamps();
        });

        Schema::create('alert_deliveries', function (Blueprint $t) {
            $t->id();
            $t->foreignId('alert_id')->constrained()->cascadeOnDelete();
            $t->string('channel'); // push|whatsapp
            $t->string('recipient')->default('owner'); // owner|backup|visitor
            $t->string('provider_message_id')->nullable();
            $t->string('status')->default('queued'); // queued|sent|delivered|read|failed|skipped
            $t->string('error')->nullable();
            $t->timestamps();
        });

        Schema::create('notification_prefs', function (Blueprint $t) {
            $t->foreignId('user_id')->primary()->constrained()->cascadeOnDelete();
            $t->boolean('push_enabled')->default(true);
            $t->boolean('whatsapp_enabled')->default(false);
            $t->string('whatsapp_number_enc')->nullable();
            $t->timestamp('whatsapp_opt_in_at')->nullable();
            $t->time('quiet_from')->nullable();
            $t->time('quiet_to')->nullable();
            $t->boolean('urgent_bypass_quiet')->default(true);
            $t->string('language', 5)->default('ar');
            $t->string('reveal_after_timeout')->default('off'); // off|whatsapp|call (default off, owner opt-in)
            $t->timestamps();
        });

        Schema::create('emergency_contacts', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('name');
            $t->string('phone_enc');
            $t->string('relation')->nullable();
            $t->unsignedTinyInteger('priority')->default(1);
            $t->string('channel')->default('whatsapp');
            $t->timestamp('consent_at')->nullable();
            $t->timestamps();
        });

        Schema::create('device_tokens', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained()->cascadeOnDelete();
            $t->string('token')->unique();
            $t->string('platform')->nullable();
            $t->timestamps();
        });

        // Stickers store / sponsors / ads / directory (tables now, endpoints in a later pass)
        Schema::create('sponsors', function (Blueprint $t) {
            $t->id();
            $t->string('name');
            $t->string('logo_path')->nullable();
            $t->string('contact_name')->nullable();
            $t->string('contact_phone')->nullable();
            $t->string('status')->default('active');
            $t->timestamps();
        });
        Schema::create('sponsor_campaigns', function (Blueprint $t) {
            $t->id();
            $t->foreignId('sponsor_id')->constrained()->cascadeOnDelete();
            $t->date('starts_on');
            $t->date('ends_on');
            $t->unsignedInteger('stickers_quota')->default(0);
            $t->decimal('price_per_sticker', 10, 2)->default(0);
            $t->foreignId('vehicle_type_id')->nullable()->constrained();
            $t->string('governorate')->nullable();
            $t->string('status')->default('draft');
            $t->timestamps();
        });
        Schema::create('sticker_products', function (Blueprint $t) {
            $t->id();
            $t->string('name');
            $t->foreignId('vehicle_type_id')->nullable()->constrained();
            $t->string('size_label');
            $t->string('material');
            $t->decimal('price', 10, 2);
            $t->boolean('sponsored')->default(false);
            $t->foreignId('sponsor_campaign_id')->nullable()->constrained();
            $t->string('sponsor_slot_layout')->nullable();
            $t->boolean('active')->default(true);
            $t->timestamps();
        });
        Schema::create('sticker_orders', function (Blueprint $t) {
            $t->id();
            $t->foreignId('user_id')->constrained();
            $t->foreignId('vehicle_id')->constrained();
            $t->foreignId('sticker_product_id')->constrained();
            $t->unsignedSmallInteger('quantity')->default(1);
            $t->string('status')->default('pending');
            $t->string('shipping_name');
            $t->string('shipping_phone_enc');
            $t->string('address_line');
            $t->string('city');
            $t->string('governorate');
            $t->string('payment_method')->nullable();
            $t->string('payment_status')->default('unpaid');
            $t->string('payment_ref')->nullable();
            $t->decimal('total', 10, 2);
            $t->timestamps();
        });
        Schema::create('ad_placements', function (Blueprint $t) {
            $t->id();
            $t->string('key')->unique();
            $t->boolean('allows_emergency')->default(false); // must stay false: no ads in scan/emergency flow
            $t->timestamps();
        });
        Schema::create('ads', function (Blueprint $t) {
            $t->id();
            $t->foreignId('sponsor_id')->constrained()->cascadeOnDelete();
            $t->string('placement_key')->index();
            $t->string('image_path');
            $t->string('title');
            $t->string('target_url')->nullable();
            $t->timestamp('starts_at')->nullable();
            $t->timestamp('ends_at')->nullable();
            $t->foreignId('vehicle_type_id')->nullable()->constrained();
            $t->string('governorate')->nullable();
            $t->string('status')->default('draft');
            $t->timestamps();
        });
        Schema::create('ad_events', function (Blueprint $t) {
            $t->id();
            $t->foreignId('ad_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $t->string('type'); // impression|click
            $t->timestamp('created_at')->useCurrent();
        });
        Schema::create('partners', function (Blueprint $t) {
            $t->id();
            $t->string('type'); // workshop|tow|tire|battery|fuel
            $t->string('name');
            $t->string('phone')->nullable();
            $t->string('whatsapp')->nullable();
            $t->decimal('lat', 10, 7)->nullable();
            $t->decimal('lon', 10, 7)->nullable();
            $t->string('governorate')->nullable();
            $t->string('address')->nullable();
            $t->boolean('open_24h')->default(false);
            $t->json('hours_json')->nullable();
            $t->json('services_json')->nullable();
            $t->string('status')->default('pending'); // pending|verified|suspended
            $t->decimal('rating_avg', 3, 2)->nullable();
            $t->string('source')->default('own'); // own|google
            $t->string('place_id')->nullable();
            $t->timestamps();
            $t->index(['type', 'status']);
        });
        Schema::create('partner_vehicle_types', function (Blueprint $t) {
            $t->foreignId('partner_id')->constrained()->cascadeOnDelete();
            $t->foreignId('vehicle_type_id')->constrained()->cascadeOnDelete();
            $t->primary(['partner_id', 'vehicle_type_id']);
        });
        Schema::create('partner_reports', function (Blueprint $t) {
            $t->id();
            $t->foreignId('partner_id')->constrained()->cascadeOnDelete();
            $t->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $t->string('reason');
            $t->timestamps();
        });
    }

    public function down(): void
    {
        foreach (['partner_reports','partner_vehicle_types','partners','ad_events','ads','ad_placements','sticker_orders','sticker_products','sponsor_campaigns','sponsors','device_tokens','emergency_contacts','notification_prefs','alert_deliveries','alert_messages','alerts','stickers','vehicles','reason_vehicle_type','reasons','vehicle_types'] as $t) {
            Schema::dropIfExists($t);
        }
        Schema::table('users', fn (Blueprint $t) => $t->dropColumn(['phone', 'ad_free_until']));
    }
};
