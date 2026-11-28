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
