<?php

namespace App\Jobs;

use App\Models\Alert;
use App\Models\NotificationPref;
use App\Services\WhatsAppChannel;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class SendWhatsAppToOwner implements ShouldQueue
{
    use Queueable;

    public function __construct(public int $alertId) {}

    public function handle(WhatsAppChannel $wa): void
    {
        $alert = Alert::with(['sticker.vehicle', 'reason'])->find($this->alertId);
        $prefs = NotificationPref::find($alert->sticker->vehicle->user_id);
        $d = ['alert_id' => $alert->id, 'channel' => 'whatsapp', 'recipient' => 'owner'];
        // Owner WhatsApp needs its own consent. Without opt-in: skipped, push still works.
        if (! $prefs || ! $prefs->whatsapp_enabled || ! $prefs->whatsapp_opt_in_at || ! $prefs->whatsapp_number_enc) {
            $alert->deliveries()->create($d + ['status' => 'skipped', 'error' => 'owner_not_opted_in']);
            return;
        }
        $r = $wa->sendText($prefs->whatsapp_number_enc, $alert->reason->message_to_owner_ar);
        $alert->deliveries()->create($d + ['status' => $r['status'], 'provider_message_id' => $r['provider_message_id'], 'error' => $r['error']]);
    }
}
