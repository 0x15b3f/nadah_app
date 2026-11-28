<?php

use App\Http\Controllers\Owner\AuthController;
use App\Http\Controllers\Owner\OwnerController;
use App\Http\Controllers\Visitor\VisitorController;
use App\Http\Controllers\Visitor\WhatsAppWebhookController;
use Illuminate\Support\Facades\Route;

// Visitor side: no account, no app. Token-gated after the alert is created.
Route::prefix('s')->group(function () {
    Route::get('alerts/{id}/status', [VisitorController::class, 'status'])->whereNumber('id');
    Route::get('alerts/{id}/whatsapp-link', [VisitorController::class, 'whatsappLink'])->whereNumber('id');
    Route::get('{code}', [VisitorController::class, 'show']);
    Route::post('{code}/alerts', [VisitorController::class, 'store']);
});

Route::get('webhooks/whatsapp', [WhatsAppWebhookController::class, 'verify']);
Route::post('webhooks/whatsapp', [WhatsAppWebhookController::class, 'receive']);

Route::prefix('api')->group(function () {
    Route::get('vehicle-types', [OwnerController::class, 'vehicleTypes']);
    Route::get('reasons', [OwnerController::class, 'reasons']);
    Route::post('auth/register', [AuthController::class, 'register']);
    Route::post('auth/login', [AuthController::class, 'login'])->middleware('throttle:10,1');

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('me', [AuthController::class, 'me']);
        Route::get('vehicles', [OwnerController::class, 'vehicles']);
        Route::post('vehicles', [OwnerController::class, 'createVehicle']);
        Route::patch('vehicles/{id}', [OwnerController::class, 'updateVehicle']);
        Route::delete('vehicles/{id}', [OwnerController::class, 'deleteVehicle']);
        Route::post('vehicles/{id}/park', [OwnerController::class, 'park']);
        Route::post('stickers/{code}/activate', [OwnerController::class, 'activateSticker']);
        Route::get('alerts', [OwnerController::class, 'alerts']);
        Route::get('alerts/{id}', [OwnerController::class, 'alert']);
        Route::post('alerts/{id}/reply', [OwnerController::class, 'reply']);
        Route::get('settings', [OwnerController::class, 'settings']);
        Route::patch('settings', [OwnerController::class, 'updateSettings']);
        Route::get('contacts', [OwnerController::class, 'contacts']);
        Route::post('contacts', [OwnerController::class, 'addContact']);
        Route::delete('contacts/{id}', [OwnerController::class, 'deleteContact']);
        Route::post('device-tokens', [OwnerController::class, 'deviceToken']);
    });
});
