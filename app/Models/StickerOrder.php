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
