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
