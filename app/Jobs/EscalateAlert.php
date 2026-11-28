<?php

namespace App\Jobs;

use App\Models\Alert;
use App\Models\EmergencyContact;
use App\Services\WhatsAppChannel;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

class EscalateAlert implements ShouldQueue
{
    use Queueable;

    public function __construct(public int $alertId) {}

    public function handle(WhatsAppChannel $wa): void
    {
        $alert = Alert::with(['sticker.vehicle', 'reason'])->find($this->alertId);
        if (! $alert || $alert->status !== 'pending') {
            return; // already answered
        }
        $alert->update(['status' => 'escalated']);
        $alert->messages()->create(['direction' => 'system', 'channel' => 'web', 'body' => 'مفيش رد لحد دلوقتي. بنحاول نوصل لجهة اتصال احتياطية.']);
        $uid = $alert->sticker->vehicle->user_id;
        foreach (EmergencyContact::where('user_id', $uid)->whereNotNull('consent_at')->orderBy('priority')->get() as $c) {
            $r = $wa->sendText($c->phone_enc, $alert->reason->message_to_owner_ar);
            $alert->deliveries()->create(['channel' => 'whatsapp', 'recipient' => 'backup', 'status' => $r['status'], 'provider_message_id' => $r['provider_message_id'], 'error' => $r['error']]);
        }
    }
}
