<?php

namespace App\Http\Controllers\Visitor;

use App\Http\Controllers\Controller;
use App\Jobs\EscalateAlert;
use App\Jobs\SendPush;
use App\Jobs\SendWhatsAppToOwner;
use App\Models\Alert;
use App\Models\NotificationPref;
use App\Models\Reason;
use App\Models\Sticker;
use App\Services\VehicleCard;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class VisitorController extends Controller
{
    private function activeSticker(string $code): Sticker
    {
        return Sticker::with('vehicle.type')->where('public_code', $code)->where('status', 'active')
            ->whereHas('vehicle', fn ($q) => $q->where('active', true))->firstOrFail();
    }

    /** Scan page data: vehicle card + matching reasons. No plate, no owner info. */
    public function show(Request $r, string $code): JsonResponse
    {
        $s = $this->activeSticker($code);
        $reasons = Reason::whereHas('vehicleTypes', fn ($q) => $q->where('vehicle_types.id', $s->vehicle->vehicle_type_id))
            ->orderBy('sort_order')->get(['key', 'label_ar', 'urgency']);
        $pre = $r->query('r');
        return response()->json([
            'vehicle' => VehicleCard::for($s->vehicle),
            'reasons' => $reasons,
            'preselected_reason' => $reasons->contains('key', $pre) ? $pre : null,
        ]);
    }

    public function store(Request $r, string $code): JsonResponse
    {
        $s = $this->activeSticker($code);
        $data = $r->validate([
            'reason_key' => 'required|string',
            'note' => 'nullable|string|max:200',
            'visitor_whatsapp' => 'nullable|string|regex:/^\+?[0-9]{8,15}$/',
            'consent' => 'nullable|boolean',
        ]);
        $reason = Reason::where('key', $data['reason_key'])
            ->whereHas('vehicleTypes', fn ($q) => $q->where('vehicle_types.id', $s->vehicle->vehicle_type_id))->first();
        abort_if(! $reason, 422, 'reason_not_allowed_for_vehicle');
        if (! empty($data['note']) && $this->looksLikeContactInfo($data['note'])) {
            abort(422, 'note_cannot_contain_contact_info');
        }
        if (! empty($data['visitor_whatsapp']) && empty($data['consent'])) {
            abort(422, 'whatsapp_requires_consent');
        }

        $ipHash = hash('sha256', $r->ip().config('app.key'));
        $cfg = config('nadah.rate_limit');
        $recent = Alert::where('sticker_id', $s->id)->where('scanner_ip_hash', $ipHash)
            ->where('created_at', '>=', now()->subMinutes($cfg['window_minutes']))->count();
        abort_if($recent >= $cfg['alerts_per_window'], 429, 'too_many_alerts');

        $token = Str::random(40);
        $alert = Alert::create([
            'sticker_id' => $s->id, 'reason_id' => $reason->id, 'note' => $data['note'] ?? null,
            'visitor_token_hash' => hash('sha256', $token), 'scanner_ip_hash' => $ipHash,
            'status' => 'pending',
            'vehicle_snapshot' => VehicleCard::for($s->vehicle),
            'visitor_whatsapp_enc' => $data['visitor_whatsapp'] ?? null,
            'visitor_opt_in_at' => ! empty($data['visitor_whatsapp']) ? now() : null,
            'whatsapp_ref' => strtoupper(Str::random(8)),
            'escalate_at' => now()->addMinutes(config('nadah.escalate_minutes')),
        ]);
        $alert->messages()->create(['direction' => 'visitor', 'channel' => 'web', 'reply_key' => $reason->key, 'body' => $reason->message_to_owner_ar.($alert->note ? ' — '.$alert->note : '')]);

        SendPush::dispatch($alert->id);
        SendWhatsAppToOwner::dispatch($alert->id);
        EscalateAlert::dispatch($alert->id)->delay($alert->escalate_at);

        return response()->json([
            'alert_id' => $alert->id, 'token' => $token, 'status' => $alert->status,
            'escalate_at' => $alert->escalate_at->toIso8601String(),
            'whatsapp_ref' => $alert->whatsapp_ref,
        ], 201);
    }

    private function authorizedAlert(Request $r, int $id): Alert
    {
        $token = $r->header('X-Alert-Token', $r->query('token', ''));
        $alert = Alert::findOrFail($id);
        abort_unless($token && hash_equals($alert->visitor_token_hash, hash('sha256', $token)), 403, 'invalid_token');
        abort_if($alert->created_at->lt(now()->subHours(config('nadah.visitor_session_hours'))), 410, 'session_expired');
        return $alert;
    }

    public function status(Request $r, int $id): JsonResponse
    {
        $alert = $this->authorizedAlert($r, $id)->load('messages', 'sticker.vehicle.user');
        $out = [
            'status' => $alert->status,
            'time_left' => max(0, (int) now()->diffInSeconds($alert->escalate_at, false)),
            'messages' => $alert->messages->map(fn ($m) => [
                'direction' => $m->direction, 'channel' => $m->channel, 'body' => $m->body, 'at' => $m->created_at->toIso8601String(),
            ])->values(),
            'whatsapp_following' => (bool) $alert->visitor_opt_in_at,
        ];
        // Owner number appears only if the owner turned the setting on AND the alert escalated. Default: never.
        if ($alert->status === 'escalated') {
            $prefs = NotificationPref::find($alert->sticker->vehicle->user_id);
            $mode = $prefs?->reveal_after_timeout ?? 'off';
            $phone = $alert->sticker->vehicle->user->phone;
            if ($mode !== 'off' && $phone) {
                $out['escalation'] = ['reveal' => $mode, 'contact' => $mode === 'call' ? 'tel:'.$phone : 'https://wa.me/'.ltrim($phone, '+')];
            }
        }
        return response()->json($out);
    }

    /** wa.me link to Nadah's business chat with the alert reference prefilled. Opening it is not enough: the visitor must send. */
    public function whatsappLink(Request $r, int $id): JsonResponse
    {
        $alert = $this->authorizedAlert($r, $id);
        $number = ltrim((string) config('nadah.whatsapp.business_number'), '+');
        abort_if($number === '', 503, 'whatsapp_not_configured');
        return response()->json([
            'link' => 'https://wa.me/'.$number.'?text='.rawurlencode('ندّه '.$alert->whatsapp_ref),
            'ref' => $alert->whatsapp_ref,
        ]);
    }

    private function looksLikeContactInfo(string $s): bool
    {
        $digits = preg_replace('/[\s\-\.]/u', '', strtr($s, ['٠'=>'0','١'=>'1','٢'=>'2','٣'=>'3','٤'=>'4','٥'=>'5','٦'=>'6','٧'=>'7','٨'=>'8','٩'=>'9']));
        return (bool) preg_match('/[0-9]{7,}/', $digits) || (bool) preg_match('/@|https?:|wa\.me/i', $s);
    }
}
