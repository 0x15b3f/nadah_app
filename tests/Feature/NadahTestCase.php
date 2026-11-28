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
