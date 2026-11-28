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
