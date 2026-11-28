<?php

namespace App\Http\Controllers\Owner;

use App\Http\Controllers\Controller;
use App\Models\Alert;
use App\Models\DeviceToken;
use App\Models\EmergencyContact;
use App\Models\NotificationPref;
use App\Models\Reason;
use App\Models\Sticker;
use App\Models\Vehicle;
use App\Models\VehicleType;
use App\Services\ReplyService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class OwnerController extends Controller
{
    // ---- catalog (public) ----
    public function vehicleTypes()
    {
        return VehicleType::orderBy('id')->get(['id', 'slug', 'name_ar', 'icon']);
    }

    public function reasons(Request $r)
    {
        $q = Reason::orderBy('sort_order');
        if ($slug = $r->query('vehicle_type')) {
            $q->whereHas('vehicleTypes', fn ($x) => $x->where('slug', $slug));
        }
        return $q->get(['key', 'label_ar', 'urgency']);
    }

    // ---- vehicles ----
    private function rules(bool $create): array
    {
        $req = $create ? 'required' : 'sometimes';
        return [
            'vehicle_type_id' => [$req, 'exists:vehicle_types,id'],
            'plate_text' => 'nullable|string|max:20', 'make' => 'nullable|string|max:50', 'model' => 'nullable|string|max:50',
            'year' => 'nullable|integer|between:1950,2100', 'color' => 'nullable|string|max:30',
            'display_name' => 'nullable|string|max:60', 'visitor_note' => 'nullable|string|max:80',
            'show_plate_prefix' => 'sometimes|boolean', 'show_model' => 'sometimes|boolean', 'active' => 'sometimes|boolean',
        ];
    }

    private function mine(Request $r, int $id): Vehicle
    {
        return Vehicle::where('user_id', $r->user()->id)->findOrFail($id);
    }

    public function vehicles(Request $r)
    {
        return Vehicle::with('type', 'stickers:id,vehicle_id,public_code,status')->where('user_id', $r->user()->id)->get();
    }

    public function createVehicle(Request $r)
    {
        $v = Vehicle::create($r->validate($this->rules(true)) + ['user_id' => $r->user()->id]);
        return response()->json($v->load('type'), 201);
    }

    public function updateVehicle(Request $r, int $id)
    {
        $v = $this->mine($r, $id);
        $v->update($r->validate($this->rules(false)));
        return $v->fresh('type');
    }

    public function deleteVehicle(Request $r, int $id)
    {
        $this->mine($r, $id)->delete();
        return response()->noContent();
    }

    public function park(Request $r, int $id)
    {
        $v = $this->mine($r, $id);
        $parked = $r->boolean('parked', true);
        $v->update(['parked_at' => $parked ? now() : null, 'parked_source' => $parked ? 'owner' : null]);
        return $v->fresh();
    }

    // ---- stickers ----
    public function activateSticker(Request $r, string $code)
    {
        $d = $r->validate(['vehicle_id' => 'required|integer']);
        $v = $this->mine($r, $d['vehicle_id']);
        $s = Sticker::where('public_code', $code)->firstOrFail();
        abort_if($s->status !== 'unassigned', 409, 'sticker_already_activated');
        $s->update(['vehicle_id' => $v->id, 'status' => 'active', 'activated_at' => now()]);
        return $s->fresh();
    }

    // ---- alerts ----
    private function myAlerts(Request $r)
    {
        return Alert::with('reason:id,key,label_ar,urgency', 'sticker.vehicle:id,display_name,user_id')
            ->whereHas('sticker.vehicle', fn ($q) => $q->where('user_id', $r->user()->id));
    }

    public function alerts(Request $r)
    {
        return $this->myAlerts($r)->latest('id')->limit(50)->get()->map(fn ($a) => $this->alertOut($a));
    }

    public function alert(Request $r, int $id)
    {
        return $this->alertOut($this->myAlerts($r)->with('messages')->findOrFail($id), true);
    }

    private function alertOut(Alert $a, bool $full = false): array
    {
        $o = ['id' => $a->id, 'status' => $a->status, 'reason' => $a->reason, 'vehicle' => $a->sticker->vehicle->display_name,
              'created_at' => $a->created_at->toIso8601String(), 'escalate_at' => $a->escalate_at->toIso8601String(),
              'visitor_following_on_whatsapp' => (bool) $a->visitor_opt_in_at]; // never the visitor's number
        if ($full) {
            $o['messages'] = $a->messages->map(fn ($m) => ['direction' => $m->direction, 'channel' => $m->channel, 'body' => $m->body, 'at' => $m->created_at->toIso8601String()]);
        }
        return $o;
    }

    public function reply(Request $r, int $id, ReplyService $replies)
    {
        $a = $this->myAlerts($r)->findOrFail($id);
        $d = $r->validate([
            'reply_key' => ['nullable', Rule::in(array_keys(ReplyService::REPLIES)), 'required_without:text'],
            'text' => 'nullable|string|max:200|required_without:reply_key',
        ]);
        $m = $replies->ownerReply($a, 'app', $d['reply_key'] ?? null, $d['text'] ?? null);
        return response()->json(['status' => $a->fresh()->status, 'message' => $m], 201);
    }

    // ---- settings ----
    public function settings(Request $r)
    {
        $p = NotificationPref::firstOrCreate(['user_id' => $r->user()->id]);
        return $this->prefsOut($p->fresh());
    }

    public function updateSettings(Request $r)
    {
        $d = $r->validate([
            'push_enabled' => 'sometimes|boolean', 'whatsapp_enabled' => 'sometimes|boolean',
            'whatsapp_number' => ['sometimes', 'regex:/^\+?[0-9]{8,15}$/'], 'whatsapp_consent' => 'sometimes|boolean',
            'quiet_from' => 'nullable|date_format:H:i', 'quiet_to' => 'nullable|date_format:H:i',
            'urgent_bypass_quiet' => 'sometimes|boolean', 'language' => 'sometimes|in:ar,en',
            'reveal_after_timeout' => 'sometimes|in:off,whatsapp,call',
        ]);
        $p = NotificationPref::firstOrCreate(['user_id' => $r->user()->id]);
        if (isset($d['whatsapp_number'])) {
            abort_unless($r->boolean('whatsapp_consent'), 422, 'whatsapp_requires_consent');
            $p->whatsapp_number_enc = $d['whatsapp_number'];
            $p->whatsapp_opt_in_at = now();
        }
        $p->fill(collect($d)->except(['whatsapp_number', 'whatsapp_consent'])->all())->save();
        return $this->prefsOut($p->fresh());
    }

    private function prefsOut(NotificationPref $p): array
    {
        return ['push_enabled' => $p->push_enabled, 'whatsapp_enabled' => $p->whatsapp_enabled,
                'whatsapp_opted_in' => (bool) $p->whatsapp_opt_in_at, 'quiet_from' => $p->quiet_from, 'quiet_to' => $p->quiet_to,
                'urgent_bypass_quiet' => $p->urgent_bypass_quiet, 'language' => $p->language,
                'reveal_after_timeout' => $p->reveal_after_timeout];
    }

    public function addContact(Request $r)
    {
        $d = $r->validate(['name' => 'required|string|max:80', 'phone' => ['required', 'regex:/^\+?[0-9]{8,15}$/'],
            'relation' => 'nullable|string|max:40', 'priority' => 'nullable|integer|between:1,5', 'consent' => 'required|accepted']);
        $c = EmergencyContact::create(['user_id' => $r->user()->id, 'name' => $d['name'], 'phone_enc' => $d['phone'],
            'relation' => $d['relation'] ?? null, 'priority' => $d['priority'] ?? 1, 'consent_at' => now()]);
        return response()->json(['id' => $c->id, 'name' => $c->name, 'priority' => $c->priority], 201);
    }

    public function contacts(Request $r)
    {
        return EmergencyContact::where('user_id', $r->user()->id)->orderBy('priority')->get()->map(fn ($c) => ['id' => $c->id, 'name' => $c->name, 'relation' => $c->relation, 'priority' => $c->priority]);
    }

    public function deleteContact(Request $r, int $id)
    {
        EmergencyContact::where('user_id', $r->user()->id)->findOrFail($id)->delete();
        return response()->noContent();
    }

    public function deviceToken(Request $r)
    {
        $d = $r->validate(['token' => 'required|string|max:255', 'platform' => 'nullable|in:ios,android']);
        DeviceToken::updateOrCreate(['token' => $d['token']], ['user_id' => $r->user()->id, 'platform' => $d['platform'] ?? null]);
        return response()->json(['ok' => true], 201);
    }
}
