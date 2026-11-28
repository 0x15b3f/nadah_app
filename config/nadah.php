<?php

return [
    'escalate_minutes' => 10,
    'visitor_session_hours' => 24,
    'rate_limit' => ['alerts_per_window' => 3, 'window_minutes' => 10],
    'whatsapp' => [
        'driver' => env('NADAH_WHATSAPP_DRIVER', 'log'), // log | cloud (cloud not wired yet)
        'business_number' => env('NADAH_WHATSAPP_NUMBER', ''),
        'app_secret' => env('NADAH_WHATSAPP_APP_SECRET', ''),
        'verify_token' => env('NADAH_WHATSAPP_VERIFY_TOKEN', ''),
    ],
    'public_url' => env('NADAH_PUBLIC_URL', 'https://nadah.app'),
];
