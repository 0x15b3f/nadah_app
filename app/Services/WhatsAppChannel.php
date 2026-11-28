<?php

namespace App\Services;

use Illuminate\Support\Facades\Log;

/** Driver seam. 'log' records the send; a Cloud API driver plugs in here later. */
class WhatsAppChannel
{
    /** @return array{status:string, provider_message_id:?string, error:?string} */
    public function sendText(string $to, string $body): array
    {
        if (config('nadah.whatsapp.driver') === 'log') {
            Log::info('whatsapp.send', ['to_hash' => substr(sha1($to), 0, 8), 'len' => strlen($body)]);
            return ['status' => 'sent', 'provider_message_id' => 'log-'.bin2hex(random_bytes(4)), 'error' => null];
        }
        return ['status' => 'failed', 'provider_message_id' => null, 'error' => 'cloud_driver_not_configured'];
    }
}
