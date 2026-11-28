<?php

namespace App\Console\Commands;

use App\Models\Sticker;
use Illuminate\Console\Command;
use Illuminate\Support\Str;

class GenerateStickers extends Command
{
    protected $signature = 'nadah:stickers:generate {count=10}';
    protected $description = 'Create unassigned stickers with random public codes (admin/print batch)';

    public function handle(): int
    {
        $alphabet = 'ABCDEFGHJKMNPQRSTVWXYZ23456789'; // no look-alikes
        for ($i = 0; $i < (int) $this->argument('count'); $i++) {
            do {
                $code = collect(range(1, 10))->map(fn () => $alphabet[random_int(0, strlen($alphabet) - 1)])->implode('');
            } while (Sticker::where('public_code', $code)->exists());
            Sticker::create(['public_code' => $code]);
            $this->line($code);
        }
        return 0;
    }
}
