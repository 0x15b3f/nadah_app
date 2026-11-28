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
