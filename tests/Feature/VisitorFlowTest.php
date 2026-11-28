<?php

use App\Jobs\EscalateAlert;
use App\Jobs\SendPush;
use App\Jobs\SendWhatsAppToOwner;
use App\Models\Alert;
use App\Models\EmergencyContact;
use App\Models\NotificationPref;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\Sanctum;

it('scan page shows card and reasons without plate or owner', function () {
    $r = $this->getJson('/s/N7K4QD2X9M?r=flat_tire')->assertOk();
    $r->assertJsonPath('vehicle.color', 'أبيض')->assertJsonPath('preselected_reason', 'flat_tire');
    $json = $r->getContent();
    $this->assertStringNotContainsString('1234', $json);
    $this->assertStringNotContainsString('1111111111', $json);
    $this->assertStringNotContainsString('Owner', $json);
    $this->assertArrayNotHasKey('plate_prefix', $r->json('vehicle'));
    $this->assertArrayNotHasKey('model', $r->json('vehicle')); // hidden unless owner enables
});

it('plate prefix shows letters only when enabled', function () {
    $this->vehicle->update(['show_plate_prefix' => true, 'show_model' => true]);
    $card = $this->getJson('/s/N7K4QD2X9M')->json('vehicle');
    $this->assertSame('س ط ن', $card['plate_prefix']);
    $this->assertSame('Corolla', $card['model']);
    $this->assertStringNotContainsString('1234', json_encode($card, JSON_UNESCAPED_UNICODE));
});

it('unknown or inactive sticker is 404', function () {
    $this->getJson('/s/NOPE')->assertNotFound();
    $this->sticker->update(['status' => 'disabled']);
    $this->getJson('/s/N7K4QD2X9M')->assertNotFound();
});

it('reasons are filtered by vehicle type', function () {
    $keys = collect($this->getJson('/s/N7K4QD2X9M')->json('reasons'))->pluck('key');
    $this->assertTrue($keys->contains('window_open'));
    $this->assertFalse($keys->contains('left_item'));
    $moto = collect($this->getJson('/api/reasons?vehicle_type=motorcycle')->json())->pluck('key');
    $this->assertFalse($moto->contains('window_open'));
    $this->assertFalse($moto->contains('lights_on'));
});

it('creating alert queues push whatsapp and escalation', function () {
    $r = $this->scan(['note' => 'تحت العمارة'])->assertCreated();
    $this->assertNotEmpty($r->json('token'));
    Queue::assertPushed(SendPush::class);
    Queue::assertPushed(SendWhatsAppToOwner::class);
    Queue::assertPushed(EscalateAlert::class, fn ($j) => $j->delay !== null);
    $a = Alert::first();
    $this->assertSame('pending', $a->status);
    $this->assertEqualsWithDelta(600, now()->diffInSeconds($a->escalate_at), 5);
    $this->assertSame(hash('sha256', $r->json('token')), $a->visitor_token_hash); // token stored hashed
});

it('reason not allowed for vehicle type is rejected', function () {
    $this->scan([], 'left_item')->assertStatus(422);
});

it('note with phone or link is rejected', function () {
    $this->scan(['note' => 'كلمني 01012345678'])->assertStatus(422);
    $this->scan(['note' => 'كلمني ٠١٠١٢٣٤٥٦٧٨'])->assertStatus(422);
    $this->scan(['note' => 'wa.me/2010'])->assertStatus(422);
    $this->assertSame(0, Alert::count());
});

it('rate limit per device per sticker', function () {
    foreach (range(1, 3) as $_) { $this->scan()->assertCreated(); }
    $this->scan()->assertStatus(429);
});

it('status needs the token', function () {
    $r = $this->scan()->assertCreated();
    $id = $r->json('alert_id');
    $this->getJson("/s/alerts/$id/status")->assertForbidden();
    $this->getJson("/s/alerts/$id/status?token=wrong")->assertForbidden();
    $this->getJson("/s/alerts/$id/status", ['X-Alert-Token' => $r->json('token')])->assertOk()->assertJsonPath('status', 'pending');
});

it('session expires after 24h', function () {
    $r = $this->scan()->assertCreated();
    $this->travel(25)->hours();
    $this->getJson('/s/alerts/'.$r->json('alert_id').'/status?token='.$r->json('token'))->assertStatus(410);
});

it('owner reply reaches browser without any phone number', function () {
    $r = $this->scan()->assertCreated();
    $id = $r->json('alert_id');
    Sanctum::actingAs($this->owner);
    $this->postJson("/api/alerts/$id/reply", ['reply_key' => 'five_min'])->assertCreated()->assertJsonPath('status', 'acknowledged');
    $s = $this->getJson("/s/alerts/$id/status?token=".$r->json('token'))->assertOk();
    $s->assertJsonPath('status', 'acknowledged');
    $this->assertSame('٥ دقايق', collect($s->json('messages'))->firstWhere('direction', 'owner')['body']);
    $this->assertStringNotContainsString('1111111111', $s->getContent());
    $this->assertNull(Alert::first()->visitor_whatsapp_enc); // nothing collected
});

it('whatsapp requires consent and inbound message opens window', function () {
    $this->scan(['visitor_whatsapp' => '+201222222222'])->assertStatus(422); // no consent
    config(['nadah.whatsapp.app_secret' => 'shh']);
    $r = $this->scan()->assertCreated();
    $id = $r->json('alert_id');
    $link = $this->getJson("/s/alerts/$id/whatsapp-link?token=".$r->json('token'))->assertOk();
    $this->assertStringContainsString('wa.me/201000000000', $link->json('link'));
    $a = Alert::find($id);
    $this->assertNull($a->whatsapp_window_until); // link opened but nothing sent yet

    $payload = json_encode(['entry' => [['changes' => [['value' => ['messages' => [['from' => '201222222222', 'text' => ['body' => 'ندّه '.$a->whatsapp_ref]]]]]]]]]);
    $this->call('POST', '/webhooks/whatsapp', [], [], [], ['CONTENT_TYPE' => 'application/json', 'HTTP_X_HUB_SIGNATURE_256' => 'sha256='.hash_hmac('sha256', $payload, 'shh')], $payload)->assertOk();
    $a->refresh();
    $this->assertNotNull($a->whatsapp_window_until);
    $this->assertTrue($a->whatsapp_window_until->isFuture());
    $this->assertSame('201222222222', $a->visitor_whatsapp_enc);
});

it('webhook rejects bad signature', function () {
    config(['nadah.whatsapp.app_secret' => 'shh']);
    $this->postJson('/webhooks/whatsapp', ['entry' => []], ['X-Hub-Signature-256' => 'sha256=bad'])->assertForbidden();
});

it('whatsapp skipped when window closed but browser still gets reply', function () {
    $r = $this->scan(['visitor_whatsapp' => '+201222222222', 'consent' => true])->assertCreated();
    $id = $r->json('alert_id');
    Sanctum::actingAs($this->owner);
    $this->postJson("/api/alerts/$id/reply", ['reply_key' => 'coming_now'])->assertCreated();
    $d = Alert::find($id)->deliveries()->where('recipient', 'visitor')->first();
    $this->assertSame('skipped', $d->status);
    $this->assertSame('no_service_window_template_required', $d->error);
    $this->getJson("/s/alerts/$id/status?token=".$r->json('token'))->assertJsonPath('status', 'acknowledged');
});

it('whatsapp sent to visitor when window open', function () {
    $r = $this->scan(['visitor_whatsapp' => '+201222222222', 'consent' => true])->assertCreated();
    $id = $r->json('alert_id');
    Alert::find($id)->update(['whatsapp_window_until' => now()->addHours(2)]);
    Sanctum::actingAs($this->owner);
    $this->postJson("/api/alerts/$id/reply", ['text' => 'نازل حالًا'])->assertCreated();
    $this->assertSame('sent', Alert::find($id)->deliveries()->where('recipient', 'visitor')->first()->status);
});

it('owner whatsapp skipped without opt in and sent with it', function () {
    $r = $this->scan()->assertCreated();
    (new SendWhatsAppToOwner($r->json('alert_id')))->handle(app(\App\Services\WhatsAppChannel::class));
    $this->assertSame('owner_not_opted_in', Alert::first()->deliveries()->first()->error);

    NotificationPref::create(['user_id' => $this->owner->id, 'whatsapp_enabled' => true, 'whatsapp_number_enc' => '+201111111111', 'whatsapp_opt_in_at' => now()]);
    (new SendWhatsAppToOwner($r->json('alert_id')))->handle(app(\App\Services\WhatsAppChannel::class));
    $this->assertSame('sent', Alert::first()->deliveries()->latest('id')->first()->status);
});

it('quiet hours skip normal but not urgent', function () {
    NotificationPref::create(['user_id' => $this->owner->id, 'quiet_from' => '00:00:00', 'quiet_to' => '23:59:59', 'urgent_bypass_quiet' => true]);
    $normal = $this->scan([], 'lights_on')->json('alert_id');
    $urgent = $this->scan([], 'blocking')->json('alert_id');
    (new SendPush($normal))->handle();
    (new SendPush($urgent))->handle();
    $this->assertSame('quiet_hours', Alert::find($normal)->deliveries()->first()->error);
    $this->assertNotSame('quiet_hours', Alert::find($urgent)->deliveries()->first()->error);
});

it('escalation runs only if still pending', function () {
    $a = $this->scan()->json('alert_id');
    $b = $this->scan()->json('alert_id');
    Sanctum::actingAs($this->owner);
    $this->postJson("/api/alerts/$b/reply", ['reply_key' => 'thanks'])->assertCreated();
    (new EscalateAlert($a))->handle(app(\App\Services\WhatsAppChannel::class));
    (new EscalateAlert($b))->handle(app(\App\Services\WhatsAppChannel::class));
    $this->assertSame('escalated', Alert::find($a)->status);
    $this->assertSame('acknowledged', Alert::find($b)->status);
});

it('escalation notifies only consented backup contacts', function () {
    EmergencyContact::create(['user_id' => $this->owner->id, 'name' => 'Ahmed', 'phone_enc' => '+201333333333', 'priority' => 1, 'consent_at' => now()]);
    EmergencyContact::create(['user_id' => $this->owner->id, 'name' => 'NoConsent', 'phone_enc' => '+201444444444', 'priority' => 2]);
    $id = $this->scan()->json('alert_id');
    (new EscalateAlert($id))->handle(app(\App\Services\WhatsAppChannel::class));
    $this->assertSame(1, Alert::find($id)->deliveries()->where('recipient', 'backup')->count());
});

it('owner number never leaks after escalation by default', function () {
    $r = $this->scan()->assertCreated();
    $id = $r->json('alert_id');
    (new EscalateAlert($id))->handle(app(\App\Services\WhatsAppChannel::class));
    $s = $this->getJson("/s/alerts/$id/status?token=".$r->json('token'))->assertOk();
    $s->assertJsonPath('status', 'escalated')->assertJsonMissingPath('escalation');
    $this->assertStringNotContainsString('1111111111', $s->getContent());
});

it('reveal only when owner opted in', function () {
    NotificationPref::create(['user_id' => $this->owner->id, 'reveal_after_timeout' => 'whatsapp']);
    $r = $this->scan()->assertCreated();
    $id = $r->json('alert_id');
    $before = $this->getJson("/s/alerts/$id/status?token=".$r->json('token'));
    $before->assertJsonMissingPath('escalation'); // not before escalation
    (new EscalateAlert($id))->handle(app(\App\Services\WhatsAppChannel::class));
    $this->getJson("/s/alerts/$id/status?token=".$r->json('token'))->assertJsonPath('escalation.reveal', 'whatsapp');
});

it('owner cannot reply to someone elses alert', function () {
    $id = $this->scan()->json('alert_id');
    $other = \App\Models\User::create(['name' => 'X', 'phone' => '+201555555555', 'password' => 'secret-pass-1']);
    Sanctum::actingAs($other);
    $this->postJson("/api/alerts/$id/reply", ['reply_key' => 'coming_now'])->assertNotFound();
    $this->getJson("/api/alerts/$id")->assertNotFound();
});

it('owner alert view hides visitor number', function () {
    $r = $this->scan(['visitor_whatsapp' => '+201222222222', 'consent' => true])->assertCreated();
    Sanctum::actingAs($this->owner);
    $res = $this->getJson('/api/alerts/'.$r->json('alert_id'))->assertOk();
    $res->assertJsonPath('visitor_following_on_whatsapp', true);
    $this->assertStringNotContainsString('1222222222', $res->getContent());
});
