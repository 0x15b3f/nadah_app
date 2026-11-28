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
