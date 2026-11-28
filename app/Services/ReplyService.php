<?php

namespace App\Services;

use App\Models\Alert;
use App\Models\AlertDelivery;
use App\Models\AlertMessage;

class ReplyService
{
    public const REPLIES = [
        'coming_now' => 'جاي دلوقتي',
        'five_min' => '٥ دقايق',
        'not_here' => 'مش موجود',
        'thanks' => 'شكرًا، هشوفها',
    ];

    public function __construct(private WhatsAppChannel $wa) {}

    /** Owner reply, from app or WhatsApp. First reply stops the 10-minute timer. */
    public function ownerReply(Alert $alert, string $channel, ?string $replyKey, ?string $text): AlertMessage
    {
        $body = $replyKey ? self::REPLIES[$replyKey] : (string) $text;
        $msg = $alert->messages()->create([
            'direction' => 'owner', 'channel' => $channel, 'reply_key' => $replyKey, 'body' => $body,
        ]);
        if (in_array($alert->status, ['pending', 'escalated'], true)) {
            $alert->update(['status' => 'acknowledged', 'acknowledged_at' => now()]);
        }
        $this->relayToVisitorWhatsApp($alert, $body);
        return $msg;
    }

    /** Visitor gets the reply on WhatsApp only if opted in AND the 24h window is open. Browser always works. */
    private function relayToVisitorWhatsApp(Alert $alert, string $body): void
    {
        if (! $alert->visitor_whatsapp_enc || ! $alert->visitor_opt_in_at) {
            return;
        }
        $d = new AlertDelivery(['alert_id' => $alert->id, 'channel' => 'whatsapp', 'recipient' => 'visitor']);
        if (! $alert->whatsapp_window_until || $alert->whatsapp_window_until->isPast()) {
            $d->fill(['status' => 'skipped', 'error' => 'no_service_window_template_required'])->save();
            return;
        }
        $r = $this->wa->sendText($alert->visitor_whatsapp_enc, $body);
        $d->fill(['status' => $r['status'], 'provider_message_id' => $r['provider_message_id'], 'error' => $r['error']])->save();
    }
}
