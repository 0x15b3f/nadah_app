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
