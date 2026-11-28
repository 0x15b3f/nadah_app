<?php

namespace App\Http\Controllers\Visitor;

use App\Http\Controllers\Controller;
use App\Models\Alert;
use App\Models\NotificationPref;
use App\Services\ReplyService;
use Illuminate\Http\Request;

class WhatsAppWebhookController extends Controller
{
    public function verify(Request $r)
    {
        $t = config('nadah.whatsapp.verify_token');
        abort_unless($t !== '' && $r->query('hub_verify_token') === $t, 403);
        return response($r->query('hub_challenge'), 200);
    }

    public function receive(Request $r, ReplyService $replies)
    {
        $secret = config('nadah.whatsapp.app_secret');
        $sig = (string) $r->header('X-Hub-Signature-256');
        abort_unless($secret !== '' && hash_equals('sha256='.hash_hmac('sha256', $r->getContent(), $secret), $sig), 403, 'bad_signature');

        $msg = $r->input('entry.0.changes.0.value.messages.0');
        if (! $msg) {
            return response()->json(['ok' => true]); // delivery statuses etc.
        }
        $from = (string) ($msg['from'] ?? '');
        $text = (string) ($msg['text']['body'] ?? '');

        // Owner tapped a reply button: payload "reply:{alert_id}:{key}"
        if (preg_match('/^reply:(\d+):(coming_now|five_min|not_here|thanks)$/', (string) ($msg['button']['payload'] ?? ''), $m)) {
            $alert = Alert::with('sticker.vehicle')->find($m[1]);
            $prefs = $alert ? NotificationPref::find($alert->sticker->vehicle->user_id) : null;
            if ($alert && $prefs && $prefs->whatsapp_number_enc && ltrim($prefs->whatsapp_number_enc, '+') === ltrim($from, '+')) {
                $replies->ownerReply($alert, 'whatsapp', $m[2], null);
            }
            return response()->json(['ok' => true]);
        }

        // Visitor sent the alert reference to Nadah's chat: this opens the 24h window.
        if (preg_match('/\b([A-Z0-9]{8})\b/', strtoupper($text), $m)) {
            $alert = Alert::where('whatsapp_ref', $m[1])->where('created_at', '>=', now()->subHours(24))->first();
            if ($alert) {
                $alert->update([
                    'visitor_whatsapp_enc' => $from, 'visitor_opt_in_at' => $alert->visitor_opt_in_at ?? now(),
                    'whatsapp_window_until' => now()->addHours(24),
                ]);
            }
        }
        return response()->json(['ok' => true]);
    }
}
