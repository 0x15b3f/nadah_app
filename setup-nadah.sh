#!/usr/bin/env bash
# setup-nadah.sh : builds the Nadah API (Laravel 12) inside an existing project.
# Run from the Laravel project root (Git Bash), after:
#   composer create-project laravel/laravel:^12.0 nadah-api && cd nadah-api
#   php artisan install:api --no-interaction
#   composer require pestphp/pest pestphp/pest-plugin-laravel --dev --with-all-dependencies
# Then:  bash setup-nadah.sh
set -e
[ -f artisan ] || { echo "Run this from the Laravel project root."; exit 1; }

echo "== 1/6 artisan make:* (generates the skeleton files)"
php artisan make:model StickerOrder --no-interaction
php artisan make:model AdPlacement --no-interaction
php artisan make:model Vehicle --no-interaction
php artisan make:model Alert --no-interaction
php artisan make:model Ad --no-interaction
php artisan make:model StickerProduct --no-interaction
php artisan make:model EmergencyContact --no-interaction
php artisan make:model AlertDelivery --no-interaction
php artisan make:model Reason --no-interaction
php artisan make:model AlertMessage --no-interaction
php artisan make:model Sticker --no-interaction
php artisan make:model Sponsor --no-interaction
php artisan make:model PartnerReport --no-interaction
php artisan make:model VehicleType --no-interaction
php artisan make:model SponsorCampaign --no-interaction
php artisan make:model Partner --no-interaction
php artisan make:model DeviceToken --no-interaction
php artisan make:model AdEvent --no-interaction
php artisan make:model NotificationPref --no-interaction
php artisan make:controller Owner/AuthController --no-interaction
php artisan make:controller Owner/OwnerController --no-interaction
php artisan make:controller Visitor/VisitorController --no-interaction
php artisan make:controller Visitor/WhatsAppWebhookController --no-interaction
php artisan make:job EscalateAlert --no-interaction
php artisan make:job SendPush --no-interaction
php artisan make:job SendWhatsAppToOwner --no-interaction
php artisan make:command GenerateStickers --command=nadah:stickers:generate --no-interaction
php artisan make:test VisitorFlowTest --pest --no-interaction
php artisan make:test OwnerApiTest --pest --no-interaction

echo "== 2/6 writing the tested code over the generated files"
mkdir -p app/Services app/Console/Commands database/seeders tests/Feature
rm -f tests/Feature/ExampleTest.php tests/Unit/ExampleTest.php

# ---- app/Models/Ad.php
cat > app/Models/Ad.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Ad extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'starts_at' => 'datetime',
            'ends_at' => 'datetime',
        ];
    }

    public function sponsor(): BelongsTo
    {
        return $this->belongsTo(Sponsor::class);
    }

    public function placement(): BelongsTo
    {
        return $this->belongsTo(AdPlacement::class, 'placement_key', 'key');
    }

    public function vehicleType(): BelongsTo
    {
        return $this->belongsTo(VehicleType::class, 'vehicle_type_id');
    }

    public function events(): HasMany
    {
        return $this->hasMany(AdEvent::class);
    }
}
NADAH_EOF

# ---- app/Models/AdEvent.php
cat > app/Models/AdEvent.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AdEvent extends Model
{
    protected $guarded = [];

    public $timestamps = false;

    protected function casts(): array
    {
        return [
            'created_at' => 'datetime',
        ];
    }

    public function ad(): BelongsTo
    {
        return $this->belongsTo(Ad::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
NADAH_EOF

# ---- app/Models/AdPlacement.php
cat > app/Models/AdPlacement.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class AdPlacement extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'allows_emergency' => 'boolean',
        ];
    }

    public function ads(): HasMany
    {
        return $this->hasMany(Ad::class, 'placement_key', 'key');
    }
}
NADAH_EOF

# ---- app/Models/Alert.php
cat > app/Models/Alert.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Alert extends Model
{
    protected $guarded = [];

    protected $hidden = ['visitor_token_hash', 'visitor_whatsapp_enc', 'scanner_ip_hash', 'device_hash'];

    protected function casts(): array
    {
        return [
            'vehicle_snapshot' => 'array',
            'escalate_at' => 'datetime',
            'acknowledged_at' => 'datetime',
            'visitor_opt_in_at' => 'datetime',
            'whatsapp_window_until' => 'datetime',
            'visitor_whatsapp_enc' => 'encrypted',
        ];
    }

    public function sticker(): BelongsTo
    {
        return $this->belongsTo(Sticker::class);
    }

    public function reason(): BelongsTo
    {
        return $this->belongsTo(Reason::class);
    }

    public function messages(): HasMany
    {
        return $this->hasMany(AlertMessage::class, 'alert_id', 'id');
    }

    public function deliveries(): HasMany
    {
        return $this->hasMany(AlertDelivery::class);
    }
}
NADAH_EOF

# ---- app/Models/AlertDelivery.php
cat > app/Models/AlertDelivery.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AlertDelivery extends Model
{
    protected $guarded = [];

    public function alert(): BelongsTo
    {
        return $this->belongsTo(Alert::class);
    }
}
NADAH_EOF

# ---- app/Models/AlertMessage.php
cat > app/Models/AlertMessage.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AlertMessage extends Model
{
    protected $guarded = [];

    public function alert(): BelongsTo
    {
        return $this->belongsTo(Alert::class);
    }
}
NADAH_EOF

# ---- app/Models/DeviceToken.php
cat > app/Models/DeviceToken.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DeviceToken extends Model
{
    protected $guarded = [];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
NADAH_EOF

# ---- app/Models/EmergencyContact.php
cat > app/Models/EmergencyContact.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class EmergencyContact extends Model
{
    protected $guarded = [];

    protected $hidden = ['phone_enc'];

    protected function casts(): array
    {
        return [
            'phone_enc' => 'encrypted',
            'consent_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
NADAH_EOF

# ---- app/Models/NotificationPref.php
cat > app/Models/NotificationPref.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class NotificationPref extends Model
{
    protected $guarded = [];

    protected $table = 'notification_prefs';

    protected $primaryKey = 'user_id';

    public $incrementing = false;

    protected $hidden = ['whatsapp_number_enc'];

    protected function casts(): array
    {
        return [
            'push_enabled' => 'boolean',
            'whatsapp_enabled' => 'boolean',
            'urgent_bypass_quiet' => 'boolean',
            'whatsapp_opt_in_at' => 'datetime',
            'whatsapp_number_enc' => 'encrypted',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
NADAH_EOF

# ---- app/Models/Partner.php
cat > app/Models/Partner.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Partner extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'hours_json' => 'array',
            'services_json' => 'array',
            'open_24h' => 'boolean',
            'lat' => 'decimal:7',
            'lon' => 'decimal:7',
            'rating_avg' => 'decimal:2',
        ];
    }

    public function vehicleTypes(): BelongsToMany
    {
        return $this->belongsToMany(VehicleType::class, 'partner_vehicle_types');
    }

    public function reports(): HasMany
    {
        return $this->hasMany(PartnerReport::class);
    }
}
NADAH_EOF

# ---- app/Models/PartnerReport.php
cat > app/Models/PartnerReport.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PartnerReport extends Model
{
    protected $guarded = [];

    public function partner(): BelongsTo
    {
        return $this->belongsTo(Partner::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
NADAH_EOF

# ---- app/Models/Reason.php
cat > app/Models/Reason.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Reason extends Model
{
    protected $guarded = [];

    public function vehicleTypes(): BelongsToMany
    {
        return $this->belongsToMany(VehicleType::class, 'reason_vehicle_type');
    }

    public function alerts(): HasMany
    {
        return $this->hasMany(Alert::class);
    }
}
NADAH_EOF

# ---- app/Models/Sponsor.php
cat > app/Models/Sponsor.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Sponsor extends Model
{
    protected $guarded = [];

    public function campaigns(): HasMany
    {
        return $this->hasMany(SponsorCampaign::class);
    }

    public function ads(): HasMany
    {
        return $this->hasMany(Ad::class);
    }
}
NADAH_EOF

# ---- app/Models/SponsorCampaign.php
cat > app/Models/SponsorCampaign.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class SponsorCampaign extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'starts_on' => 'date',
            'ends_on' => 'date',
            'price_per_sticker' => 'decimal:2',
        ];
    }

    public function sponsor(): BelongsTo
    {
        return $this->belongsTo(Sponsor::class);
    }

    public function vehicleType(): BelongsTo
    {
        return $this->belongsTo(VehicleType::class, 'vehicle_type_id');
    }

    public function stickers(): HasMany
    {
        return $this->hasMany(Sticker::class, 'sponsor_campaign_id');
    }
}
NADAH_EOF

# ---- app/Models/Sticker.php
cat > app/Models/Sticker.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Sticker extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'activated_at' => 'datetime',
        ];
    }

    public function vehicle(): BelongsTo
    {
        return $this->belongsTo(Vehicle::class);
    }

    public function alerts(): HasMany
    {
        return $this->hasMany(Alert::class);
    }

    public function campaign(): BelongsTo
    {
        return $this->belongsTo(SponsorCampaign::class, 'sponsor_campaign_id');
    }
}
NADAH_EOF

# ---- app/Models/StickerOrder.php
cat > app/Models/StickerOrder.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class StickerOrder extends Model
{
    protected $guarded = [];

    protected $hidden = ['shipping_phone_enc'];

    protected function casts(): array
    {
        return [
            'total' => 'decimal:2',
            'shipping_phone_enc' => 'encrypted',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function vehicle(): BelongsTo
    {
        return $this->belongsTo(Vehicle::class);
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(StickerProduct::class, 'sticker_product_id');
    }

    public function stickers(): HasMany
    {
        return $this->hasMany(Sticker::class, 'order_id');
    }
}
NADAH_EOF

# ---- app/Models/StickerProduct.php
cat > app/Models/StickerProduct.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class StickerProduct extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'price' => 'decimal:2',
            'sponsored' => 'boolean',
            'active' => 'boolean',
        ];
    }

    public function vehicleType(): BelongsTo
    {
        return $this->belongsTo(VehicleType::class, 'vehicle_type_id');
    }

    public function campaign(): BelongsTo
    {
        return $this->belongsTo(SponsorCampaign::class, 'sponsor_campaign_id');
    }

    public function orders(): HasMany
    {
        return $this->hasMany(StickerOrder::class, 'sticker_product_id');
    }
}
NADAH_EOF

# ---- app/Models/User.php
cat > app/Models/User.php <<'NADAH_EOF'
<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    /**
     * The attributes that are mass assignable.
     *
     * @var list<string>
     */
    protected $fillable = [
        'name',
        'email',
        'phone',
        'password',
    ];

    /**
     * The attributes that should be hidden for serialization.
     *
     * @var list<string>
     */
    protected $hidden = [
        'password',
        'remember_token',
    ];

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'ad_free_until' => 'datetime',
        ];
    }

    public function vehicles(): HasMany
    {
        return $this->hasMany(Vehicle::class);
    }

    public function notificationPrefs(): HasOne
    {
        return $this->hasOne(NotificationPref::class);
    }

    public function emergencyContacts(): HasMany
    {
        return $this->hasMany(EmergencyContact::class);
    }

    public function deviceTokens(): HasMany
    {
        return $this->hasMany(DeviceToken::class);
    }

    public function stickerOrders(): HasMany
    {
        return $this->hasMany(StickerOrder::class);
    }
}
NADAH_EOF

# ---- app/Models/Vehicle.php
cat > app/Models/Vehicle.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Vehicle extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'parked_at' => 'datetime',
            'show_plate_prefix' => 'boolean',
            'show_model' => 'boolean',
            'active' => 'boolean',
            'year' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function type(): BelongsTo
    {
        return $this->belongsTo(VehicleType::class, 'vehicle_type_id');
    }

    public function stickers(): HasMany
    {
        return $this->hasMany(Sticker::class);
    }
}
NADAH_EOF

# ---- app/Models/VehicleType.php
cat > app/Models/VehicleType.php <<'NADAH_EOF'
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class VehicleType extends Model
{
    protected $guarded = [];

    public function vehicles(): HasMany
    {
        return $this->hasMany(Vehicle::class);
    }

    public function reasons(): BelongsToMany
    {
        return $this->belongsToMany(Reason::class, 'reason_vehicle_type');
    }

    public function partners(): BelongsToMany
    {
        return $this->belongsToMany(Partner::class, 'partner_vehicle_types');
    }
}
NADAH_EOF

# ---- app/Services/VehicleCard.php
cat > app/Services/VehicleCard.php <<'NADAH_EOF'
<?php

namespace App\Services;

use App\Models\Vehicle;

/** What a visitor may see. Never the full plate, owner name, or any phone number. */
class VehicleCard
{
    public static function for(Vehicle $v): array
    {
        $v->loadMissing('type');
        $card = [
            'type' => $v->type->slug,
            'type_name_ar' => $v->type->name_ar,
            'color' => $v->color,
            'parked' => $v->parked_at !== null,
            'parked_updated_at' => $v->parked_at?->toIso8601String(),
            'note' => $v->visitor_note,
            'photo' => $v->photo_path ? asset('storage/'.$v->photo_path) : null,
        ];
        if ($v->show_model) {
            $card['make'] = $v->make;
            $card['model'] = $v->model;
        }
        if ($v->show_plate_prefix && $v->plate_text) {
            // letters only, first 3. Digits are never shown.
            preg_match_all('/\p{L}/u', $v->plate_text, $m);
            $card['plate_prefix'] = implode(' ', array_slice($m[0], 0, 3));
        }
        return $card;
    }
}
NADAH_EOF

# ---- app/Services/WhatsAppChannel.php
cat > app/Services/WhatsAppChannel.php <<'NADAH_EOF'
<?php

namespace App\Services;

use Illuminate\Support\Facades\Log;

/** Driver seam. 'log' records the send; a Cloud API driver plugs in here later. */
class WhatsAppChannel
{
    /** @return array{status:string, provider_message_id:?string, error:?string} */
    public function sendText(string $to, string $body): array
    {
        if (config('nadah.whatsapp.driver') === 'log') {
            Log::info('whatsapp.send', ['to_hash' => substr(sha1($to), 0, 8), 'len' => strlen($body)]);
            return ['status' => 'sent', 'provider_message_id' => 'log-'.bin2hex(random_bytes(4)), 'error' => null];
        }
        return ['status' => 'failed', 'provider_message_id' => null, 'error' => 'cloud_driver_not_configured'];
    }
}
NADAH_EOF

# ---- app/Services/ReplyService.php
cat > app/Services/ReplyService.php <<'NADAH_EOF'
<?php

namespace App\Services;

use App\Models\Alert;
use App\Models\AlertDelivery;
use App\Models\AlertMessage;

class ReplyService
{
    public const REPLIES = [
        'coming_now' => 'جاي دلوقتي',
        'five_min' => '٥ دقايق',
        'not_here' => 'مش موجود',
        'thanks' => 'شكرًا، هشوفها',
    ];

    public function __construct(private WhatsAppChannel $wa) {}

    /** Owner reply, from app or WhatsApp. First reply stops the 10-minute timer. */
    public function ownerReply(Alert $alert, string $channel, ?string $replyKey, ?string $text): AlertMessage
    {
        $body = $replyKey ? self::REPLIES[$replyKey] : (string) $text;
        $msg = $alert->messages()->create([
            'direction' => 'owner', 'channel' => $channel, 'reply_key' => $replyKey, 'body' => $body,
        ]);
        if (in_array($alert->status, ['pending', 'escalated'], true)) {
            $alert->update(['status' => 'acknowledged', 'acknowledged_at' => now()]);
        }
        $this->relayToVisitorWhatsApp($alert, $body);
        return $msg;
    }

    /** Visitor gets the reply on WhatsApp only if opted in AND the 24h window is open. Browser always works. */
    private function relayToVisitorWhatsApp(Alert $alert, string $body): void
    {
        if (! $alert->visitor_whatsapp_enc || ! $alert->visitor_opt_in_at) {
            return;
        }
        $d = new AlertDelivery(['alert_id' => $alert->id, 'channel' => 'whatsapp', 'recipient' => 'visitor']);
        if (! $alert->whatsapp_window_until || $alert->whatsapp_window_until->isPast()) {
            $d->fill(['status' => 'skipped', 'error' => 'no_service_window_template_required'])->save();
            return;
        }
        $r = $this->wa->sendText($alert->visitor_whatsapp_enc, $body);
        $d->fill(['status' => $r['status'], 'provider_message_id' => $r['provider_message_id'], 'error' => $r['error']])->save();
    }
}
NADAH_EOF

# ---- app/Jobs/EscalateAlert.php
cat > app/Jobs/EscalateAlert.php <<'NADAH_EOF'
<?php

namespace App\Jobs;

use App\Models\Alert;
use App\Models\EmergencyContact;
use App\Services\WhatsAppChannel;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class EscalateAlert implements ShouldQueue
{
    use Queueable;

    public function __construct(public int $alertId) {}

    public function handle(WhatsAppChannel $wa): void
    {
        $alert = Alert::with(['sticker.vehicle', 'reason'])->find($this->alertId);
        if (! $alert || $alert->status !== 'pending') {
            return; // already answered
        }
        $alert->update(['status' => 'escalated']);
        $alert->messages()->create(['direction' => 'system', 'channel' => 'web', 'body' => 'مفيش رد لحد دلوقتي. بنحاول نوصل لجهة اتصال احتياطية.']);
        $uid = $alert->sticker->vehicle->user_id;
        foreach (EmergencyContact::where('user_id', $uid)->whereNotNull('consent_at')->orderBy('priority')->get() as $c) {
            $r = $wa->sendText($c->phone_enc, $alert->reason->message_to_owner_ar);
            $alert->deliveries()->create(['channel' => 'whatsapp', 'recipient' => 'backup', 'status' => $r['status'], 'provider_message_id' => $r['provider_message_id'], 'error' => $r['error']]);
        }
    }
}
NADAH_EOF

# ---- app/Jobs/SendPush.php
cat > app/Jobs/SendPush.php <<'NADAH_EOF'
<?php

namespace App\Jobs;

use App\Models\Alert;
use App\Models\NotificationPref;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class SendPush implements ShouldQueue
{
    use Queueable;

    public function __construct(public int $alertId) {}

    public function handle(): void
    {
        $alert = Alert::with(['sticker.vehicle.user', 'reason'])->find($this->alertId);
        $user = $alert->sticker->vehicle->user;
        $prefs = NotificationPref::find($user->id);
        $high = $alert->reason->urgency === 'high';
        $d = ['alert_id' => $alert->id, 'channel' => 'push', 'recipient' => 'owner'];
        if ($prefs && ! $prefs->push_enabled) {
            $alert->deliveries()->create($d + ['status' => 'skipped', 'error' => 'push_disabled']);
            return;
        }
        if ($prefs && $prefs->quiet_from && $prefs->quiet_to && self::inQuiet($prefs) && ! ($high && $prefs->urgent_bypass_quiet)) {
            $alert->deliveries()->create($d + ['status' => 'skipped', 'error' => 'quiet_hours']);
            return;
        }
        $tokens = $user->hasMany(\App\Models\DeviceToken::class)->count();
        // FCM driver plugs in here. Until then: recorded, not delivered.
        $alert->deliveries()->create($d + ['status' => $tokens ? 'sent' : 'skipped', 'error' => $tokens ? null : 'no_device_token']);
    }

    private static function inQuiet(NotificationPref $p): bool
    {
        $now = now()->format('H:i:s');
        return $p->quiet_from <= $p->quiet_to
            ? ($now >= $p->quiet_from && $now < $p->quiet_to)
            : ($now >= $p->quiet_from || $now < $p->quiet_to);
    }
}
NADAH_EOF

# ---- app/Jobs/SendWhatsAppToOwner.php
cat > app/Jobs/SendWhatsAppToOwner.php <<'NADAH_EOF'
<?php

namespace App\Jobs;

use App\Models\Alert;
use App\Models\NotificationPref;
use App\Services\WhatsAppChannel;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class SendWhatsAppToOwner implements ShouldQueue
{
    use Queueable;

    public function __construct(public int $alertId) {}

    public function handle(WhatsAppChannel $wa): void
    {
        $alert = Alert::with(['sticker.vehicle', 'reason'])->find($this->alertId);
        $prefs = NotificationPref::find($alert->sticker->vehicle->user_id);
        $d = ['alert_id' => $alert->id, 'channel' => 'whatsapp', 'recipient' => 'owner'];
        // Owner WhatsApp needs its own consent. Without opt-in: skipped, push still works.
        if (! $prefs || ! $prefs->whatsapp_enabled || ! $prefs->whatsapp_opt_in_at || ! $prefs->whatsapp_number_enc) {
            $alert->deliveries()->create($d + ['status' => 'skipped', 'error' => 'owner_not_opted_in']);
            return;
        }
        $r = $wa->sendText($prefs->whatsapp_number_enc, $alert->reason->message_to_owner_ar);
        $alert->deliveries()->create($d + ['status' => $r['status'], 'provider_message_id' => $r['provider_message_id'], 'error' => $r['error']]);
    }
}
NADAH_EOF

# ---- app/Http/Controllers/Owner/AuthController.php
cat > app/Http/Controllers/Owner/AuthController.php <<'NADAH_EOF'
<?php

namespace App\Http\Controllers\Owner;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function register(Request $r)
    {
        $d = $r->validate([
            'name' => 'required|string|max:100',
            'phone' => ['required', 'regex:/^\+?[0-9]{8,15}$/', 'unique:users,phone'],
            'password' => 'required|string|min:8',
        ]);
        $u = User::create($d);
        return response()->json(['token' => $u->createToken('app')->plainTextToken, 'user' => $this->out($u)], 201);
    }

    public function login(Request $r)
    {
        $d = $r->validate(['phone' => 'required|string', 'password' => 'required|string']);
        $u = User::where('phone', $d['phone'])->first();
        abort_unless($u && Hash::check($d['password'], $u->password), 422, 'invalid_credentials');
        return response()->json(['token' => $u->createToken('app')->plainTextToken, 'user' => $this->out($u)]);
    }

    public function me(Request $r)
    {
        return response()->json($this->out($r->user()));
    }

    private function out(User $u): array
    {
        return ['id' => $u->id, 'name' => $u->name, 'phone' => $u->phone];
    }
}
NADAH_EOF

# ---- app/Http/Controllers/Owner/OwnerController.php
cat > app/Http/Controllers/Owner/OwnerController.php <<'NADAH_EOF'
<?php

namespace App\Http\Controllers\Owner;

use App\Http\Controllers\Controller;
use App\Models\Alert;
use App\Models\DeviceToken;
use App\Models\EmergencyContact;
use App\Models\NotificationPref;
use App\Models\Reason;
use App\Models\Sticker;
use App\Models\Vehicle;
use App\Models\VehicleType;
use App\Services\ReplyService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class OwnerController extends Controller
{
    // ---- catalog (public) ----
    public function vehicleTypes()
    {
        return VehicleType::orderBy('id')->get(['id', 'slug', 'name_ar', 'icon']);
    }

    public function reasons(Request $r)
    {
        $q = Reason::orderBy('sort_order');
        if ($slug = $r->query('vehicle_type')) {
            $q->whereHas('vehicleTypes', fn ($x) => $x->where('slug', $slug));
        }
        return $q->get(['key', 'label_ar', 'urgency']);
    }

    // ---- vehicles ----
    private function rules(bool $create): array
    {
        $req = $create ? 'required' : 'sometimes';
        return [
            'vehicle_type_id' => [$req, 'exists:vehicle_types,id'],
            'plate_text' => 'nullable|string|max:20', 'make' => 'nullable|string|max:50', 'model' => 'nullable|string|max:50',
            'year' => 'nullable|integer|between:1950,2100', 'color' => 'nullable|string|max:30',
            'display_name' => 'nullable|string|max:60', 'visitor_note' => 'nullable|string|max:80',
            'show_plate_prefix' => 'sometimes|boolean', 'show_model' => 'sometimes|boolean', 'active' => 'sometimes|boolean',
        ];
    }

    private function mine(Request $r, int $id): Vehicle
    {
        return Vehicle::where('user_id', $r->user()->id)->findOrFail($id);
    }

    public function vehicles(Request $r)
    {
        return Vehicle::with('type', 'stickers:id,vehicle_id,public_code,status')->where('user_id', $r->user()->id)->get();
    }

    public function createVehicle(Request $r)
    {
        $v = Vehicle::create($r->validate($this->rules(true)) + ['user_id' => $r->user()->id]);
        return response()->json($v->load('type'), 201);
    }

    public function updateVehicle(Request $r, int $id)
    {
        $v = $this->mine($r, $id);
        $v->update($r->validate($this->rules(false)));
        return $v->fresh('type');
    }

    public function deleteVehicle(Request $r, int $id)
    {
        $this->mine($r, $id)->delete();
        return response()->noContent();
    }

    public function park(Request $r, int $id)
    {
        $v = $this->mine($r, $id);
        $parked = $r->boolean('parked', true);
        $v->update(['parked_at' => $parked ? now() : null, 'parked_source' => $parked ? 'owner' : null]);
        return $v->fresh();
    }

    // ---- stickers ----
    public function activateSticker(Request $r, string $code)
    {
        $d = $r->validate(['vehicle_id' => 'required|integer']);
        $v = $this->mine($r, $d['vehicle_id']);
        $s = Sticker::where('public_code', $code)->firstOrFail();
        abort_if($s->status !== 'unassigned', 409, 'sticker_already_activated');
        $s->update(['vehicle_id' => $v->id, 'status' => 'active', 'activated_at' => now()]);
        return $s->fresh();
    }

    // ---- alerts ----
    private function myAlerts(Request $r)
    {
        return Alert::with('reason:id,key,label_ar,urgency', 'sticker.vehicle:id,display_name,user_id')
            ->whereHas('sticker.vehicle', fn ($q) => $q->where('user_id', $r->user()->id));
    }

    public function alerts(Request $r)
    {
        return $this->myAlerts($r)->latest('id')->limit(50)->get()->map(fn ($a) => $this->alertOut($a));
    }

    public function alert(Request $r, int $id)
    {
        return $this->alertOut($this->myAlerts($r)->with('messages')->findOrFail($id), true);
    }

    private function alertOut(Alert $a, bool $full = false): array
    {
        $o = ['id' => $a->id, 'status' => $a->status, 'reason' => $a->reason, 'vehicle' => $a->sticker->vehicle->display_name,
              'created_at' => $a->created_at->toIso8601String(), 'escalate_at' => $a->escalate_at->toIso8601String(),
              'visitor_following_on_whatsapp' => (bool) $a->visitor_opt_in_at]; // never the visitor's number
        if ($full) {
            $o['messages'] = $a->messages->map(fn ($m) => ['direction' => $m->direction, 'channel' => $m->channel, 'body' => $m->body, 'at' => $m->created_at->toIso8601String()]);
        }
        return $o;
    }

    public function reply(Request $r, int $id, ReplyService $replies)
    {
        $a = $this->myAlerts($r)->findOrFail($id);
        $d = $r->validate([
            'reply_key' => ['nullable', Rule::in(array_keys(ReplyService::REPLIES)), 'required_without:text'],
            'text' => 'nullable|string|max:200|required_without:reply_key',
        ]);
        $m = $replies->ownerReply($a, 'app', $d['reply_key'] ?? null, $d['text'] ?? null);
        return response()->json(['status' => $a->fresh()->status, 'message' => $m], 201);
    }

    // ---- settings ----
    public function settings(Request $r)
    {
        $p = NotificationPref::firstOrCreate(['user_id' => $r->user()->id]);
        return $this->prefsOut($p->fresh());
    }

    public function updateSettings(Request $r)
    {
        $d = $r->validate([
            'push_enabled' => 'sometimes|boolean', 'whatsapp_enabled' => 'sometimes|boolean',
            'whatsapp_number' => ['sometimes', 'regex:/^\+?[0-9]{8,15}$/'], 'whatsapp_consent' => 'sometimes|boolean',
            'quiet_from' => 'nullable|date_format:H:i', 'quiet_to' => 'nullable|date_format:H:i',
            'urgent_bypass_quiet' => 'sometimes|boolean', 'language' => 'sometimes|in:ar,en',
            'reveal_after_timeout' => 'sometimes|in:off,whatsapp,call',
        ]);
        $p = NotificationPref::firstOrCreate(['user_id' => $r->user()->id]);
        if (isset($d['whatsapp_number'])) {
            abort_unless($r->boolean('whatsapp_consent'), 422, 'whatsapp_requires_consent');
            $p->whatsapp_number_enc = $d['whatsapp_number'];
            $p->whatsapp_opt_in_at = now();
        }
        $p->fill(collect($d)->except(['whatsapp_number', 'whatsapp_consent'])->all())->save();
        return $this->prefsOut($p->fresh());
    }

    private function prefsOut(NotificationPref $p): array
    {
        return ['push_enabled' => $p->push_enabled, 'whatsapp_enabled' => $p->whatsapp_enabled,
                'whatsapp_opted_in' => (bool) $p->whatsapp_opt_in_at, 'quiet_from' => $p->quiet_from, 'quiet_to' => $p->quiet_to,
                'urgent_bypass_quiet' => $p->urgent_bypass_quiet, 'language' => $p->language,
                'reveal_after_timeout' => $p->reveal_after_timeout];
    }

    public function addContact(Request $r)
    {
        $d = $r->validate(['name' => 'required|string|max:80', 'phone' => ['required', 'regex:/^\+?[0-9]{8,15}$/'],
            'relation' => 'nullable|string|max:40', 'priority' => 'nullable|integer|between:1,5', 'consent' => 'required|accepted']);
        $c = EmergencyContact::create(['user_id' => $r->user()->id, 'name' => $d['name'], 'phone_enc' => $d['phone'],
            'relation' => $d['relation'] ?? null, 'priority' => $d['priority'] ?? 1, 'consent_at' => now()]);
        return response()->json(['id' => $c->id, 'name' => $c->name, 'priority' => $c->priority], 201);
    }

    public function contacts(Request $r)
    {
        return EmergencyContact::where('user_id', $r->user()->id)->orderBy('priority')->get()->map(fn ($c) => ['id' => $c->id, 'name' => $c->name, 'relation' => $c->relation, 'priority' => $c->priority]);
    }

    public function deleteContact(Request $r, int $id)
    {
        EmergencyContact::where('user_id', $r->user()->id)->findOrFail($id)->delete();
        return response()->noContent();
    }

    public function deviceToken(Request $r)
    {
        $d = $r->validate(['token' => 'required|string|max:255', 'platform' => 'nullable|in:ios,android']);
        DeviceToken::updateOrCreate(['token' => $d['token']], ['user_id' => $r->user()->id, 'platform' => $d['platform'] ?? null]);
        return response()->json(['ok' => true], 201);
    }
}
NADAH_EOF

# ---- app/Http/Controllers/Visitor/VisitorController.php
cat > app/Http/Controllers/Visitor/VisitorController.php <<'NADAH_EOF'
<?php

namespace App\Http\Controllers\Visitor;

use App\Http\Controllers\Controller;
use App\Jobs\EscalateAlert;
use App\Jobs\SendPush;
use App\Jobs\SendWhatsAppToOwner;
use App\Models\Alert;
use App\Models\NotificationPref;
use App\Models\Reason;
use App\Models\Sticker;
use App\Services\VehicleCard;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class VisitorController extends Controller
{
    private function activeSticker(string $code): Sticker
    {
        return Sticker::with('vehicle.type')->where('public_code', $code)->where('status', 'active')
            ->whereHas('vehicle', fn ($q) => $q->where('active', true))->firstOrFail();
    }

    /** Scan page data: vehicle card + matching reasons. No plate, no owner info. */
    public function show(Request $r, string $code): JsonResponse
    {
        $s = $this->activeSticker($code);
        $reasons = Reason::whereHas('vehicleTypes', fn ($q) => $q->where('vehicle_types.id', $s->vehicle->vehicle_type_id))
            ->orderBy('sort_order')->get(['key', 'label_ar', 'urgency']);
        $pre = $r->query('r');
        return response()->json([
            'vehicle' => VehicleCard::for($s->vehicle),
            'reasons' => $reasons,
            'preselected_reason' => $reasons->contains('key', $pre) ? $pre : null,
        ]);
    }

    public function store(Request $r, string $code): JsonResponse
    {
        $s = $this->activeSticker($code);
        $data = $r->validate([
            'reason_key' => 'required|string',
            'note' => 'nullable|string|max:200',
            'visitor_whatsapp' => 'nullable|string|regex:/^\+?[0-9]{8,15}$/',
            'consent' => 'nullable|boolean',
        ]);
        $reason = Reason::where('key', $data['reason_key'])
            ->whereHas('vehicleTypes', fn ($q) => $q->where('vehicle_types.id', $s->vehicle->vehicle_type_id))->first();
        abort_if(! $reason, 422, 'reason_not_allowed_for_vehicle');
        if (! empty($data['note']) && $this->looksLikeContactInfo($data['note'])) {
            abort(422, 'note_cannot_contain_contact_info');
        }
        if (! empty($data['visitor_whatsapp']) && empty($data['consent'])) {
            abort(422, 'whatsapp_requires_consent');
        }

        $ipHash = hash('sha256', $r->ip().config('app.key'));
        $cfg = config('nadah.rate_limit');
        $recent = Alert::where('sticker_id', $s->id)->where('scanner_ip_hash', $ipHash)
            ->where('created_at', '>=', now()->subMinutes($cfg['window_minutes']))->count();
        abort_if($recent >= $cfg['alerts_per_window'], 429, 'too_many_alerts');

        $token = Str::random(40);
        $alert = Alert::create([
            'sticker_id' => $s->id, 'reason_id' => $reason->id, 'note' => $data['note'] ?? null,
            'visitor_token_hash' => hash('sha256', $token), 'scanner_ip_hash' => $ipHash,
            'status' => 'pending',
            'vehicle_snapshot' => VehicleCard::for($s->vehicle),
            'visitor_whatsapp_enc' => $data['visitor_whatsapp'] ?? null,
            'visitor_opt_in_at' => ! empty($data['visitor_whatsapp']) ? now() : null,
            'whatsapp_ref' => strtoupper(Str::random(8)),
            'escalate_at' => now()->addMinutes(config('nadah.escalate_minutes')),
        ]);
        $alert->messages()->create(['direction' => 'visitor', 'channel' => 'web', 'reply_key' => $reason->key, 'body' => $reason->message_to_owner_ar.($alert->note ? ' — '.$alert->note : '')]);

        SendPush::dispatch($alert->id);
        SendWhatsAppToOwner::dispatch($alert->id);
        EscalateAlert::dispatch($alert->id)->delay($alert->escalate_at);

        return response()->json([
            'alert_id' => $alert->id, 'token' => $token, 'status' => $alert->status,
            'escalate_at' => $alert->escalate_at->toIso8601String(),
            'whatsapp_ref' => $alert->whatsapp_ref,
        ], 201);
    }

    private function authorizedAlert(Request $r, int $id): Alert
    {
        $token = $r->header('X-Alert-Token', $r->query('token', ''));
        $alert = Alert::findOrFail($id);
        abort_unless($token && hash_equals($alert->visitor_token_hash, hash('sha256', $token)), 403, 'invalid_token');
        abort_if($alert->created_at->lt(now()->subHours(config('nadah.visitor_session_hours'))), 410, 'session_expired');
        return $alert;
    }

    public function status(Request $r, int $id): JsonResponse
    {
        $alert = $this->authorizedAlert($r, $id)->load('messages', 'sticker.vehicle.user');
        $out = [
            'status' => $alert->status,
            'time_left' => max(0, (int) now()->diffInSeconds($alert->escalate_at, false)),
            'messages' => $alert->messages->map(fn ($m) => [
                'direction' => $m->direction, 'channel' => $m->channel, 'body' => $m->body, 'at' => $m->created_at->toIso8601String(),
            ])->values(),
            'whatsapp_following' => (bool) $alert->visitor_opt_in_at,
        ];
        // Owner number appears only if the owner turned the setting on AND the alert escalated. Default: never.
        if ($alert->status === 'escalated') {
            $prefs = NotificationPref::find($alert->sticker->vehicle->user_id);
            $mode = $prefs?->reveal_after_timeout ?? 'off';
            $phone = $alert->sticker->vehicle->user->phone;
            if ($mode !== 'off' && $phone) {
                $out['escalation'] = ['reveal' => $mode, 'contact' => $mode === 'call' ? 'tel:'.$phone : 'https://wa.me/'.ltrim($phone, '+')];
            }
        }
        return response()->json($out);
    }

    /** wa.me link to Nadah's business chat with the alert reference prefilled. Opening it is not enough: the visitor must send. */
    public function whatsappLink(Request $r, int $id): JsonResponse
    {
        $alert = $this->authorizedAlert($r, $id);
        $number = ltrim((string) config('nadah.whatsapp.business_number'), '+');
        abort_if($number === '', 503, 'whatsapp_not_configured');
        return response()->json([
            'link' => 'https://wa.me/'.$number.'?text='.rawurlencode('ندّه '.$alert->whatsapp_ref),
            'ref' => $alert->whatsapp_ref,
        ]);
    }

    private function looksLikeContactInfo(string $s): bool
    {
        $digits = preg_replace('/[\s\-\.]/u', '', strtr($s, ['٠'=>'0','١'=>'1','٢'=>'2','٣'=>'3','٤'=>'4','٥'=>'5','٦'=>'6','٧'=>'7','٨'=>'8','٩'=>'9']));
        return (bool) preg_match('/[0-9]{7,}/', $digits) || (bool) preg_match('/@|https?:|wa\.me/i', $s);
    }
}
NADAH_EOF

# ---- app/Http/Controllers/Visitor/WhatsAppWebhookController.php
cat > app/Http/Controllers/Visitor/WhatsAppWebhookController.php <<'NADAH_EOF'
<?php

namespace App\Http\Controllers\Visitor;

use App\Http\Controllers\Controller;
use App\Models\Alert;
use App\Models\NotificationPref;
use App\Services\ReplyService;
use Illuminate\Http\Request;

class WhatsAppWebhookController extends Controller
{
    public function verify(Request $r)
    {
        $t = config('nadah.whatsapp.verify_token');
        abort_unless($t !== '' && $r->query('hub_verify_token') === $t, 403);
        return response($r->query('hub_challenge'), 200);
    }

    public function receive(Request $r, ReplyService $replies)
    {
        $secret = config('nadah.whatsapp.app_secret');
        $sig = (string) $r->header('X-Hub-Signature-256');
        abort_unless($secret !== '' && hash_equals('sha256='.hash_hmac('sha256', $r->getContent(), $secret), $sig), 403, 'bad_signature');

        $msg = $r->input('entry.0.changes.0.value.messages.0');
        if (! $msg) {
            return response()->json(['ok' => true]); // delivery statuses etc.
        }
        $from = (string) ($msg['from'] ?? '');
        $text = (string) ($msg['text']['body'] ?? '');

        // Owner tapped a reply button: payload "reply:{alert_id}:{key}"
        if (preg_match('/^reply:(\d+):(coming_now|five_min|not_here|thanks)$/', (string) ($msg['button']['payload'] ?? ''), $m)) {
            $alert = Alert::with('sticker.vehicle')->find($m[1]);
            $prefs = $alert ? NotificationPref::find($alert->sticker->vehicle->user_id) : null;
            if ($alert && $prefs && $prefs->whatsapp_number_enc && ltrim($prefs->whatsapp_number_enc, '+') === ltrim($from, '+')) {
                $replies->ownerReply($alert, 'whatsapp', $m[2], null);
            }
            return response()->json(['ok' => true]);
        }

        // Visitor sent the alert reference to Nadah's chat: this opens the 24h window.
        if (preg_match('/\b([A-Z0-9]{8})\b/', strtoupper($text), $m)) {
            $alert = Alert::where('whatsapp_ref', $m[1])->where('created_at', '>=', now()->subHours(24))->first();
            if ($alert) {
                $alert->update([
                    'visitor_whatsapp_enc' => $from, 'visitor_opt_in_at' => $alert->visitor_opt_in_at ?? now(),
                    'whatsapp_window_until' => now()->addHours(24),
                ]);
            }
        }
        return response()->json(['ok' => true]);
    }
}
NADAH_EOF

# ---- app/Console/Commands/GenerateStickers.php
cat > app/Console/Commands/GenerateStickers.php <<'NADAH_EOF'
<?php

namespace App\Console\Commands;

use App\Models\Sticker;
use Illuminate\Console\Command;
use Illuminate\Support\Str;

class GenerateStickers extends Command
{
    protected $signature = 'nadah:stickers:generate {count=10}';
    protected $description = 'Create unassigned stickers with random public codes (admin/print batch)';

    public function handle(): int
    {
        $alphabet = 'ABCDEFGHJKMNPQRSTVWXYZ23456789'; // no look-alikes
        for ($i = 0; $i < (int) $this->argument('count'); $i++) {
            do {
                $code = collect(range(1, 10))->map(fn () => $alphabet[random_int(0, strlen($alphabet) - 1)])->implode('');
            } while (Sticker::where('public_code', $code)->exists());
            Sticker::create(['public_code' => $code]);
            $this->line($code);
        }
        return 0;
    }
}
NADAH_EOF

# ---- config/nadah.php
cat > config/nadah.php <<'NADAH_EOF'
<?php

return [
    'escalate_minutes' => 10,
    'visitor_session_hours' => 24,
    'rate_limit' => ['alerts_per_window' => 3, 'window_minutes' => 10],
    'whatsapp' => [
        'driver' => env('NADAH_WHATSAPP_DRIVER', 'log'), // log | cloud (cloud not wired yet)
        'business_number' => env('NADAH_WHATSAPP_NUMBER', ''),
        'app_secret' => env('NADAH_WHATSAPP_APP_SECRET', ''),
        'verify_token' => env('NADAH_WHATSAPP_VERIFY_TOKEN', ''),
    ],
    'public_url' => env('NADAH_PUBLIC_URL', 'https://nadah.app'),
];
NADAH_EOF

# ---- routes/api.php
cat > routes/api.php <<'NADAH_EOF'
<?php

use App\Http\Controllers\Owner\AuthController;
use App\Http\Controllers\Owner\OwnerController;
use App\Http\Controllers\Visitor\VisitorController;
use App\Http\Controllers\Visitor\WhatsAppWebhookController;
use Illuminate\Support\Facades\Route;

// Visitor side: no account, no app. Token-gated after the alert is created.
Route::prefix('s')->group(function () {
    Route::get('alerts/{id}/status', [VisitorController::class, 'status'])->whereNumber('id');
    Route::get('alerts/{id}/whatsapp-link', [VisitorController::class, 'whatsappLink'])->whereNumber('id');
    Route::get('{code}', [VisitorController::class, 'show']);
    Route::post('{code}/alerts', [VisitorController::class, 'store']);
});

Route::get('webhooks/whatsapp', [WhatsAppWebhookController::class, 'verify']);
Route::post('webhooks/whatsapp', [WhatsAppWebhookController::class, 'receive']);

Route::prefix('api')->group(function () {
    Route::get('vehicle-types', [OwnerController::class, 'vehicleTypes']);
    Route::get('reasons', [OwnerController::class, 'reasons']);
    Route::post('auth/register', [AuthController::class, 'register']);
    Route::post('auth/login', [AuthController::class, 'login'])->middleware('throttle:10,1');

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('me', [AuthController::class, 'me']);
        Route::get('vehicles', [OwnerController::class, 'vehicles']);
        Route::post('vehicles', [OwnerController::class, 'createVehicle']);
        Route::patch('vehicles/{id}', [OwnerController::class, 'updateVehicle']);
        Route::delete('vehicles/{id}', [OwnerController::class, 'deleteVehicle']);
        Route::post('vehicles/{id}/park', [OwnerController::class, 'park']);
        Route::post('stickers/{code}/activate', [OwnerController::class, 'activateSticker']);
        Route::get('alerts', [OwnerController::class, 'alerts']);
        Route::get('alerts/{id}', [OwnerController::class, 'alert']);
        Route::post('alerts/{id}/reply', [OwnerController::class, 'reply']);
        Route::get('settings', [OwnerController::class, 'settings']);
        Route::patch('settings', [OwnerController::class, 'updateSettings']);
        Route::get('contacts', [OwnerController::class, 'contacts']);
        Route::post('contacts', [OwnerController::class, 'addContact']);
        Route::delete('contacts/{id}', [OwnerController::class, 'deleteContact']);
        Route::post('device-tokens', [OwnerController::class, 'deviceToken']);
    });
});
NADAH_EOF

# ---- database/seeders/DatabaseSeeder.php
cat > database/seeders/DatabaseSeeder.php <<'NADAH_EOF'
<?php

namespace Database\Seeders;

use App\Models\Reason;
use App\Models\VehicleType;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $types = ['car' => 'عربية', 'motorcycle' => 'موتوسيكل', 'truck' => 'نقل', 'microbus' => 'ميكروباص', 'bus' => 'أتوبيس', 'tuktuk' => 'توكتوك'];
        foreach ($types as $slug => $name) {
            VehicleType::updateOrCreate(['slug' => $slug], ['name_ar' => $name]);
        }
        $all = array_keys($types);
        $reasons = [
            ['blocking', 'قافل عليّ', 'عربيتك قافلة عليّ ومش عارف أطلع.', 'high', 1, $all],
            ['flat_tire', 'الكاوتش نايم', 'الكاوتش بتاع عربيتك نايم.', 'high', 2, $all],
            ['accident', 'خبطة أو حادثة', 'في خبطة في عربيتك.', 'high', 3, $all],
            ['lights_on', 'النور شغال', 'نور عربيتك لسه شغال.', 'normal', 4, array_diff($all, ['motorcycle'])],
            ['window_open', 'الأزاز مفتوح', 'الأزاز مفتوح.', 'normal', 5, ['car', 'truck', 'microbus', 'bus']],
            ['door_open', 'الباب مفتوح', 'الباب مفتوح.', 'normal', 6, ['car', 'truck', 'microbus', 'bus', 'tuktuk']],
            ['left_item', 'حاجة منسية جوه', 'في حاجة منسية جوه.', 'normal', 7, ['bus', 'microbus']],
            ['other', 'مشكلة تانية', 'في مشكلة في عربيتك، الزائر كاتب تفاصيل.', 'normal', 8, $all],
        ];
        foreach ($reasons as [$key, $label, $msg, $urg, $ord, $for]) {
            $r = Reason::updateOrCreate(['key' => $key], ['label_ar' => $label, 'message_to_owner_ar' => $msg, 'urgency' => $urg, 'sort_order' => $ord]);
            $r->vehicleTypes()->sync(VehicleType::whereIn('slug', $for)->pluck('id'));
        }
    }
}
NADAH_EOF

# ---- database/migrations/2026_11_28_180000_nadah_core_tables.php
cat > database/migrations/2026_11_28_180000_nadah_core_tables.php <<'NADAH_EOF'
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
NADAH_EOF

# ---- tests/Pest.php
cat > tests/Pest.php <<'NADAH_EOF'
<?php

use Tests\Feature\NadahTestCase;

pest()->extend(NadahTestCase::class)->in('Feature');
NADAH_EOF

# ---- tests/Feature/NadahTestCase.php
cat > tests/Feature/NadahTestCase.php <<'NADAH_EOF'
<?php

namespace Tests\Feature;

use App\Models\Sticker;
use App\Models\User;
use App\Models\Vehicle;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Queue;
use Tests\TestCase;

class NadahTestCase extends TestCase
{
    use RefreshDatabase;

    protected User $owner;
    protected Vehicle $vehicle;
    protected Sticker $sticker;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
        Queue::fake(); // delayed escalation must not run at dispatch; tests run jobs explicitly
        config(['nadah.whatsapp.business_number' => '+201000000000']);
        $this->owner = User::create(['name' => 'Owner', 'phone' => '+201111111111', 'password' => 'secret-pass-1']);
        $this->vehicle = Vehicle::create([
            'user_id' => $this->owner->id, 'vehicle_type_id' => 1, 'plate_text' => 'س ط ن 1234',
            'color' => 'أبيض', 'make' => 'Toyota', 'model' => 'Corolla', 'visitor_note' => 'ركنة سريعة',
        ]);
        $this->sticker = Sticker::create(['public_code' => 'N7K4QD2X9M', 'vehicle_id' => $this->vehicle->id, 'status' => 'active', 'activated_at' => now()]);
    }

    protected function scan(array $extra = [], string $reason = 'blocking')
    {
        return $this->postJson('/s/N7K4QD2X9M/alerts', ['reason_key' => $reason] + $extra);
    }
}
NADAH_EOF

# ---- tests/Feature/VisitorFlowTest.php
cat > tests/Feature/VisitorFlowTest.php <<'NADAH_EOF'
<?php

use App\Jobs\EscalateAlert;
use App\Jobs\SendPush;
use App\Jobs\SendWhatsAppToOwner;
use App\Models\Alert;
use App\Models\EmergencyContact;
use App\Models\NotificationPref;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\Sanctum;

it('scan page shows card and reasons without plate or owner', function () {
    $r = $this->getJson('/s/N7K4QD2X9M?r=flat_tire')->assertOk();
    $r->assertJsonPath('vehicle.color', 'أبيض')->assertJsonPath('preselected_reason', 'flat_tire');
    $json = $r->getContent();
    $this->assertStringNotContainsString('1234', $json);
    $this->assertStringNotContainsString('1111111111', $json);
    $this->assertStringNotContainsString('Owner', $json);
    $this->assertArrayNotHasKey('plate_prefix', $r->json('vehicle'));
    $this->assertArrayNotHasKey('model', $r->json('vehicle')); // hidden unless owner enables
});

it('plate prefix shows letters only when enabled', function () {
    $this->vehicle->update(['show_plate_prefix' => true, 'show_model' => true]);
    $card = $this->getJson('/s/N7K4QD2X9M')->json('vehicle');
    $this->assertSame('س ط ن', $card['plate_prefix']);
    $this->assertSame('Corolla', $card['model']);
    $this->assertStringNotContainsString('1234', json_encode($card, JSON_UNESCAPED_UNICODE));
});

it('unknown or inactive sticker is 404', function () {
    $this->getJson('/s/NOPE')->assertNotFound();
    $this->sticker->update(['status' => 'disabled']);
    $this->getJson('/s/N7K4QD2X9M')->assertNotFound();
});

it('reasons are filtered by vehicle type', function () {
    $keys = collect($this->getJson('/s/N7K4QD2X9M')->json('reasons'))->pluck('key');
    $this->assertTrue($keys->contains('window_open'));
    $this->assertFalse($keys->contains('left_item'));
    $moto = collect($this->getJson('/api/reasons?vehicle_type=motorcycle')->json())->pluck('key');
    $this->assertFalse($moto->contains('window_open'));
    $this->assertFalse($moto->contains('lights_on'));
});

it('creating alert queues push whatsapp and escalation', function () {
    $r = $this->scan(['note' => 'تحت العمارة'])->assertCreated();
    $this->assertNotEmpty($r->json('token'));
    Queue::assertPushed(SendPush::class);
    Queue::assertPushed(SendWhatsAppToOwner::class);
    Queue::assertPushed(EscalateAlert::class, fn ($j) => $j->delay !== null);
    $a = Alert::first();
    $this->assertSame('pending', $a->status);
    $this->assertEqualsWithDelta(600, now()->diffInSeconds($a->escalate_at), 5);
    $this->assertSame(hash('sha256', $r->json('token')), $a->visitor_token_hash); // token stored hashed
});

it('reason not allowed for vehicle type is rejected', function () {
    $this->scan([], 'left_item')->assertStatus(422);
});

it('note with phone or link is rejected', function () {
    $this->scan(['note' => 'كلمني 01012345678'])->assertStatus(422);
    $this->scan(['note' => 'كلمني ٠١٠١٢٣٤٥٦٧٨'])->assertStatus(422);
    $this->scan(['note' => 'wa.me/2010'])->assertStatus(422);
    $this->assertSame(0, Alert::count());
});

it('rate limit per device per sticker', function () {
    foreach (range(1, 3) as $_) { $this->scan()->assertCreated(); }
    $this->scan()->assertStatus(429);
});

it('status needs the token', function () {
    $r = $this->scan()->assertCreated();
    $id = $r->json('alert_id');
    $this->getJson("/s/alerts/$id/status")->assertForbidden();
    $this->getJson("/s/alerts/$id/status?token=wrong")->assertForbidden();
    $this->getJson("/s/alerts/$id/status", ['X-Alert-Token' => $r->json('token')])->assertOk()->assertJsonPath('status', 'pending');
});

it('session expires after 24h', function () {
    $r = $this->scan()->assertCreated();
    $this->travel(25)->hours();
    $this->getJson('/s/alerts/'.$r->json('alert_id').'/status?token='.$r->json('token'))->assertStatus(410);
});

it('owner reply reaches browser without any phone number', function () {
    $r = $this->scan()->assertCreated();
    $id = $r->json('alert_id');
    Sanctum::actingAs($this->owner);
    $this->postJson("/api/alerts/$id/reply", ['reply_key' => 'five_min'])->assertCreated()->assertJsonPath('status', 'acknowledged');
    $s = $this->getJson("/s/alerts/$id/status?token=".$r->json('token'))->assertOk();
    $s->assertJsonPath('status', 'acknowledged');
    $this->assertSame('٥ دقايق', collect($s->json('messages'))->firstWhere('direction', 'owner')['body']);
    $this->assertStringNotContainsString('1111111111', $s->getContent());
    $this->assertNull(Alert::first()->visitor_whatsapp_enc); // nothing collected
});

it('whatsapp requires consent and inbound message opens window', function () {
    $this->scan(['visitor_whatsapp' => '+201222222222'])->assertStatus(422); // no consent
    config(['nadah.whatsapp.app_secret' => 'shh']);
    $r = $this->scan()->assertCreated();
    $id = $r->json('alert_id');
    $link = $this->getJson("/s/alerts/$id/whatsapp-link?token=".$r->json('token'))->assertOk();
    $this->assertStringContainsString('wa.me/201000000000', $link->json('link'));
    $a = Alert::find($id);
    $this->assertNull($a->whatsapp_window_until); // link opened but nothing sent yet

    $payload = json_encode(['entry' => [['changes' => [['value' => ['messages' => [['from' => '201222222222', 'text' => ['body' => 'ندّه '.$a->whatsapp_ref]]]]]]]]]);
    $this->call('POST', '/webhooks/whatsapp', [], [], [], ['CONTENT_TYPE' => 'application/json', 'HTTP_X_HUB_SIGNATURE_256' => 'sha256='.hash_hmac('sha256', $payload, 'shh')], $payload)->assertOk();
    $a->refresh();
    $this->assertNotNull($a->whatsapp_window_until);
    $this->assertTrue($a->whatsapp_window_until->isFuture());
    $this->assertSame('201222222222', $a->visitor_whatsapp_enc);
});

it('webhook rejects bad signature', function () {
    config(['nadah.whatsapp.app_secret' => 'shh']);
    $this->postJson('/webhooks/whatsapp', ['entry' => []], ['X-Hub-Signature-256' => 'sha256=bad'])->assertForbidden();
});

it('whatsapp skipped when window closed but browser still gets reply', function () {
    $r = $this->scan(['visitor_whatsapp' => '+201222222222', 'consent' => true])->assertCreated();
    $id = $r->json('alert_id');
    Sanctum::actingAs($this->owner);
    $this->postJson("/api/alerts/$id/reply", ['reply_key' => 'coming_now'])->assertCreated();
    $d = Alert::find($id)->deliveries()->where('recipient', 'visitor')->first();
    $this->assertSame('skipped', $d->status);
    $this->assertSame('no_service_window_template_required', $d->error);
    $this->getJson("/s/alerts/$id/status?token=".$r->json('token'))->assertJsonPath('status', 'acknowledged');
});

it('whatsapp sent to visitor when window open', function () {
    $r = $this->scan(['visitor_whatsapp' => '+201222222222', 'consent' => true])->assertCreated();
    $id = $r->json('alert_id');
    Alert::find($id)->update(['whatsapp_window_until' => now()->addHours(2)]);
    Sanctum::actingAs($this->owner);
    $this->postJson("/api/alerts/$id/reply", ['text' => 'نازل حالًا'])->assertCreated();
    $this->assertSame('sent', Alert::find($id)->deliveries()->where('recipient', 'visitor')->first()->status);
});

it('owner whatsapp skipped without opt in and sent with it', function () {
    $r = $this->scan()->assertCreated();
    (new SendWhatsAppToOwner($r->json('alert_id')))->handle(app(\App\Services\WhatsAppChannel::class));
    $this->assertSame('owner_not_opted_in', Alert::first()->deliveries()->first()->error);

    NotificationPref::create(['user_id' => $this->owner->id, 'whatsapp_enabled' => true, 'whatsapp_number_enc' => '+201111111111', 'whatsapp_opt_in_at' => now()]);
    (new SendWhatsAppToOwner($r->json('alert_id')))->handle(app(\App\Services\WhatsAppChannel::class));
    $this->assertSame('sent', Alert::first()->deliveries()->latest('id')->first()->status);
});

it('quiet hours skip normal but not urgent', function () {
    NotificationPref::create(['user_id' => $this->owner->id, 'quiet_from' => '00:00:00', 'quiet_to' => '23:59:59', 'urgent_bypass_quiet' => true]);
    $normal = $this->scan([], 'lights_on')->json('alert_id');
    $urgent = $this->scan([], 'blocking')->json('alert_id');
    (new SendPush($normal))->handle();
    (new SendPush($urgent))->handle();
    $this->assertSame('quiet_hours', Alert::find($normal)->deliveries()->first()->error);
    $this->assertNotSame('quiet_hours', Alert::find($urgent)->deliveries()->first()->error);
});

it('escalation runs only if still pending', function () {
    $a = $this->scan()->json('alert_id');
    $b = $this->scan()->json('alert_id');
    Sanctum::actingAs($this->owner);
    $this->postJson("/api/alerts/$b/reply", ['reply_key' => 'thanks'])->assertCreated();
    (new EscalateAlert($a))->handle(app(\App\Services\WhatsAppChannel::class));
    (new EscalateAlert($b))->handle(app(\App\Services\WhatsAppChannel::class));
    $this->assertSame('escalated', Alert::find($a)->status);
    $this->assertSame('acknowledged', Alert::find($b)->status);
});

it('escalation notifies only consented backup contacts', function () {
    EmergencyContact::create(['user_id' => $this->owner->id, 'name' => 'Ahmed', 'phone_enc' => '+201333333333', 'priority' => 1, 'consent_at' => now()]);
    EmergencyContact::create(['user_id' => $this->owner->id, 'name' => 'NoConsent', 'phone_enc' => '+201444444444', 'priority' => 2]);
    $id = $this->scan()->json('alert_id');
    (new EscalateAlert($id))->handle(app(\App\Services\WhatsAppChannel::class));
    $this->assertSame(1, Alert::find($id)->deliveries()->where('recipient', 'backup')->count());
});

it('owner number never leaks after escalation by default', function () {
    $r = $this->scan()->assertCreated();
    $id = $r->json('alert_id');
    (new EscalateAlert($id))->handle(app(\App\Services\WhatsAppChannel::class));
    $s = $this->getJson("/s/alerts/$id/status?token=".$r->json('token'))->assertOk();
    $s->assertJsonPath('status', 'escalated')->assertJsonMissingPath('escalation');
    $this->assertStringNotContainsString('1111111111', $s->getContent());
});

it('reveal only when owner opted in', function () {
    NotificationPref::create(['user_id' => $this->owner->id, 'reveal_after_timeout' => 'whatsapp']);
    $r = $this->scan()->assertCreated();
    $id = $r->json('alert_id');
    $before = $this->getJson("/s/alerts/$id/status?token=".$r->json('token'));
    $before->assertJsonMissingPath('escalation'); // not before escalation
    (new EscalateAlert($id))->handle(app(\App\Services\WhatsAppChannel::class));
    $this->getJson("/s/alerts/$id/status?token=".$r->json('token'))->assertJsonPath('escalation.reveal', 'whatsapp');
});

it('owner cannot reply to someone elses alert', function () {
    $id = $this->scan()->json('alert_id');
    $other = \App\Models\User::create(['name' => 'X', 'phone' => '+201555555555', 'password' => 'secret-pass-1']);
    Sanctum::actingAs($other);
    $this->postJson("/api/alerts/$id/reply", ['reply_key' => 'coming_now'])->assertNotFound();
    $this->getJson("/api/alerts/$id")->assertNotFound();
});

it('owner alert view hides visitor number', function () {
    $r = $this->scan(['visitor_whatsapp' => '+201222222222', 'consent' => true])->assertCreated();
    Sanctum::actingAs($this->owner);
    $res = $this->getJson('/api/alerts/'.$r->json('alert_id'))->assertOk();
    $res->assertJsonPath('visitor_following_on_whatsapp', true);
    $this->assertStringNotContainsString('1222222222', $res->getContent());
});
NADAH_EOF

# ---- tests/Feature/OwnerApiTest.php
cat > tests/Feature/OwnerApiTest.php <<'NADAH_EOF'
<?php

use App\Models\Sticker;
use Laravel\Sanctum\Sanctum;

it('register login me', function () {
    $r = $this->postJson('/api/auth/register', ['name' => 'Ismail', 'phone' => '+201099999999', 'password' => 'long-password'])->assertCreated();
    $this->assertNotEmpty($r->json('token'));
    $this->postJson('/api/auth/register', ['name' => 'Dup', 'phone' => '+201099999999', 'password' => 'long-password'])->assertStatus(422);
    $this->postJson('/api/auth/login', ['phone' => '+201099999999', 'password' => 'nope'])->assertStatus(422);
    $t = $this->postJson('/api/auth/login', ['phone' => '+201099999999', 'password' => 'long-password'])->assertOk()->json('token');
    $this->withHeader('Authorization', "Bearer $t")->getJson('/api/me')->assertOk()->assertJsonPath('name', 'Ismail');
});

it('owner routes need auth', function () {
    $this->getJson('/api/vehicles')->assertUnauthorized();
    $this->getJson('/api/alerts')->assertUnauthorized();
});

it('vehicle crud is scoped to owner', function () {
    Sanctum::actingAs($this->owner);
    $id = $this->postJson('/api/vehicles', ['vehicle_type_id' => 6, 'color' => 'أصفر'])->assertCreated()->json('id');
    $this->patchJson("/api/vehicles/$id", ['show_plate_prefix' => true])->assertOk();
    $this->postJson("/api/vehicles/$id/park", ['parked' => true])->assertOk()->assertJsonPath('parked_source', 'owner');
    $this->assertCount(2, $this->getJson('/api/vehicles')->json());
    Sanctum::actingAs(\App\Models\User::create(['name' => 'X', 'phone' => '+201555555555', 'password' => 'secret-pass-1']));
    $this->patchJson("/api/vehicles/$id", ['color' => 'x'])->assertNotFound();
    $this->assertCount(0, $this->getJson('/api/vehicles')->json());
});

it('sticker activation', function () {
    $s = Sticker::create(['public_code' => 'FRESH12345']);
    Sanctum::actingAs($this->owner);
    $this->postJson('/api/stickers/FRESH12345/activate', ['vehicle_id' => $this->vehicle->id])->assertOk()->assertJsonPath('status', 'active');
    $this->postJson('/api/stickers/FRESH12345/activate', ['vehicle_id' => $this->vehicle->id])->assertStatus(409);
    $this->getJson('/s/FRESH12345')->assertOk();
});

it('settings whatsapp requires consent and reveal defaults off', function () {
    Sanctum::actingAs($this->owner);
    $this->getJson('/api/settings')->assertJsonPath('reveal_after_timeout', 'off')->assertJsonPath('whatsapp_opted_in', false);
    $this->patchJson('/api/settings', ['whatsapp_number' => '+201111111111'])->assertStatus(422);
    $this->patchJson('/api/settings', ['whatsapp_number' => '+201111111111', 'whatsapp_consent' => true, 'whatsapp_enabled' => true])
        ->assertOk()->assertJsonPath('whatsapp_opted_in', true);
});

it('emergency contact needs consent and hides number', function () {
    Sanctum::actingAs($this->owner);
    $this->postJson('/api/contacts', ['name' => 'A', 'phone' => '+201333333333'])->assertStatus(422);
    $r = $this->postJson('/api/contacts', ['name' => 'A', 'phone' => '+201333333333', 'consent' => true])->assertCreated();
    $this->assertStringNotContainsString('3333333', $r->getContent());
    $this->assertStringNotContainsString('3333333', $this->getJson('/api/contacts')->getContent());
});

it('catalog is seeded', function () {
    $this->assertCount(6, $this->getJson('/api/vehicle-types')->json());
    $this->assertCount(8, $this->getJson('/api/reasons')->json());
});

it('sticker generator makes unique codes', function () {
    $this->artisan('nadah:stickers:generate', ['count' => 5])->assertSuccessful();
    $this->assertSame(5, Sticker::where('status', 'unassigned')->count());
});
NADAH_EOF

# ---- app/Models/User.php
cat > app/Models/User.php <<'NADAH_EOF'
<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    /**
     * The attributes that are mass assignable.
     *
     * @var list<string>
     */
    protected $fillable = [
        'name',
        'email',
        'phone',
        'password',
    ];

    /**
     * The attributes that should be hidden for serialization.
     *
     * @var list<string>
     */
    protected $hidden = [
        'password',
        'remember_token',
    ];

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'ad_free_until' => 'datetime',
        ];
    }

    public function vehicles(): HasMany
    {
        return $this->hasMany(Vehicle::class);
    }

    public function notificationPrefs(): HasOne
    {
        return $this->hasOne(NotificationPref::class);
    }

    public function emergencyContacts(): HasMany
    {
        return $this->hasMany(EmergencyContact::class);
    }

    public function deviceTokens(): HasMany
    {
        return $this->hasMany(DeviceToken::class);
    }

    public function stickerOrders(): HasMany
    {
        return $this->hasMany(StickerOrder::class);
    }
}
NADAH_EOF

echo "== 3/6 bootstrap/app.php: apiPrefix '' (visitor routes are /s/..., owner routes /api/...)"
if ! grep -q "apiPrefix" bootstrap/app.php; then
  sed -i "s|api: __DIR__.'/../routes/api.php',|api: __DIR__.'/../routes/api.php',\n        apiPrefix: '',|" bootstrap/app.php
fi
grep -q "apiPrefix: ''" bootstrap/app.php || { echo "Could not patch bootstrap/app.php, add apiPrefix: '' to withRouting() by hand."; exit 1; }

echo "== 4/6 .env additions"
for f in .env.example .env; do
  [ -f "$f" ] || continue
  sed -i 's/^QUEUE_CONNECTION=.*/QUEUE_CONNECTION=database/' "$f"
  grep -q '^NADAH_PUBLIC_URL' "$f" || cat >> "$f" <<'NADAH_EOF'

NADAH_PUBLIC_URL=https://nadah.app
NADAH_WHATSAPP_DRIVER=log
NADAH_WHATSAPP_NUMBER=
NADAH_WHATSAPP_APP_SECRET=
NADAH_WHATSAPP_VERIFY_TOKEN=
NADAH_EOF
done

echo "== 5/6 migrate + seed"
php artisan migrate --seed --no-interaction

echo "== 6/6 tests"
./vendor/bin/pest
echo "Done. Try: php artisan nadah:stickers:generate 5 && php artisan serve"
