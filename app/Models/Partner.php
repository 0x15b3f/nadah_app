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
