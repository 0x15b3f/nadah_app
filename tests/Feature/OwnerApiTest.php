<?php

use App\Models\Sticker;
use Laravel\Sanctum\Sanctum;

it('register login me', function () {
    $r = $this->postJson('/api/auth/register', ['name' => 'Ismail', 'phone' => '+201099999999', 'password' => 'long-password'])->assertCreated();
    $this->assertNotEmpty($r->json('token'));
    $this->postJson('/api/auth/register', ['name' => 'Dup', 'phone' => '+201099999999', 'password' => 'long-password'])->assertStatus(422);
    $this->postJson('/api/auth/login', ['phone' => '+201099999999', 'password' => 'nope'])->assertStatus(422);
    $t = $this->postJson('/api/auth/login', ['phone' => '+201099999999', 'password' => 'long-password'])->assertOk()->json('token');
    $this->withHeader('Authorization', "Bearer $t")->getJson('/api/me')->assertOk()->assertJsonPath('name', 'Ismail');
});

it('owner routes need auth', function () {
    $this->getJson('/api/vehicles')->assertUnauthorized();
    $this->getJson('/api/alerts')->assertUnauthorized();
});

it('vehicle crud is scoped to owner', function () {
    Sanctum::actingAs($this->owner);
    $id = $this->postJson('/api/vehicles', ['vehicle_type_id' => 6, 'color' => 'أصفر'])->assertCreated()->json('id');
    $this->patchJson("/api/vehicles/$id", ['show_plate_prefix' => true])->assertOk();
    $this->postJson("/api/vehicles/$id/park", ['parked' => true])->assertOk()->assertJsonPath('parked_source', 'owner');
    $this->assertCount(2, $this->getJson('/api/vehicles')->json());
    Sanctum::actingAs(\App\Models\User::create(['name' => 'X', 'phone' => '+201555555555', 'password' => 'secret-pass-1']));
    $this->patchJson("/api/vehicles/$id", ['color' => 'x'])->assertNotFound();
    $this->assertCount(0, $this->getJson('/api/vehicles')->json());
});

it('sticker activation', function () {
    $s = Sticker::create(['public_code' => 'FRESH12345']);
    Sanctum::actingAs($this->owner);
    $this->postJson('/api/stickers/FRESH12345/activate', ['vehicle_id' => $this->vehicle->id])->assertOk()->assertJsonPath('status', 'active');
    $this->postJson('/api/stickers/FRESH12345/activate', ['vehicle_id' => $this->vehicle->id])->assertStatus(409);
    $this->getJson('/s/FRESH12345')->assertOk();
});

it('settings whatsapp requires consent and reveal defaults off', function () {
    Sanctum::actingAs($this->owner);
    $this->getJson('/api/settings')->assertJsonPath('reveal_after_timeout', 'off')->assertJsonPath('whatsapp_opted_in', false);
    $this->patchJson('/api/settings', ['whatsapp_number' => '+201111111111'])->assertStatus(422);
    $this->patchJson('/api/settings', ['whatsapp_number' => '+201111111111', 'whatsapp_consent' => true, 'whatsapp_enabled' => true])
        ->assertOk()->assertJsonPath('whatsapp_opted_in', true);
});

it('emergency contact needs consent and hides number', function () {
    Sanctum::actingAs($this->owner);
    $this->postJson('/api/contacts', ['name' => 'A', 'phone' => '+201333333333'])->assertStatus(422);
    $r = $this->postJson('/api/contacts', ['name' => 'A', 'phone' => '+201333333333', 'consent' => true])->assertCreated();
    $this->assertStringNotContainsString('3333333', $r->getContent());
    $this->assertStringNotContainsString('3333333', $this->getJson('/api/contacts')->getContent());
});

it('catalog is seeded', function () {
    $this->assertCount(6, $this->getJson('/api/vehicle-types')->json());
    $this->assertCount(8, $this->getJson('/api/reasons')->json());
});

it('sticker generator makes unique codes', function () {
    $this->artisan('nadah:stickers:generate', ['count' => 5])->assertSuccessful();
    $this->assertSame(5, Sticker::where('status', 'unassigned')->count());
});
