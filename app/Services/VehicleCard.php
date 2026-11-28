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
