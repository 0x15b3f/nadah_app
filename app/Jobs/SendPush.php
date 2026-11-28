<?php

namespace App\Jobs;

use App\Models\Alert;
use App\Models\NotificationPref;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class SendPush implements ShouldQueue
{
    use Queueable;

    public function __construct(public int $alertId) {}

    public function handle(): void
    {
        $alert = Alert::with(['sticker.vehicle.user', 'reason'])->find($this->alertId);
        $user = $alert->sticker->vehicle->user;
        $prefs = NotificationPref::find($user->id);
        $high = $alert->reason->urgency === 'high';
        $d = ['alert_id' => $alert->id, 'channel' => 'push', 'recipient' => 'owner'];
        if ($prefs && ! $prefs->push_enabled) {
            $alert->deliveries()->create($d + ['status' => 'skipped', 'error' => 'push_disabled']);
            return;
        }
        if ($prefs && $prefs->quiet_from && $prefs->quiet_to && self::inQuiet($prefs) && ! ($high && $prefs->urgent_bypass_quiet)) {
            $alert->deliveries()->create($d + ['status' => 'skipped', 'error' => 'quiet_hours']);
            return;
        }
        $tokens = $user->hasMany(\App\Models\DeviceToken::class)->count();
        // FCM driver plugs in here. Until then: recorded, not delivered.
        $alert->deliveries()->create($d + ['status' => $tokens ? 'sent' : 'skipped', 'error' => $tokens ? null : 'no_device_token']);
    }

    private static function inQuiet(NotificationPref $p): bool
    {
        $now = now()->format('H:i:s');
        return $p->quiet_from <= $p->quiet_to
            ? ($now >= $p->quiet_from && $now < $p->quiet_to)
            : ($now >= $p->quiet_from || $now < $p->quiet_to);
    }
}
