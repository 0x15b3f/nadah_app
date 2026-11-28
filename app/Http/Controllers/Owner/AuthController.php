<?php

namespace App\Http\Controllers\Owner;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function register(Request $r)
    {
        $d = $r->validate([
            'name' => 'required|string|max:100',
            'phone' => ['required', 'regex:/^\+?[0-9]{8,15}$/', 'unique:users,phone'],
            'password' => 'required|string|min:8',
        ]);
        $u = User::create($d);
        return response()->json(['token' => $u->createToken('app')->plainTextToken, 'user' => $this->out($u)], 201);
    }

    public function login(Request $r)
    {
        $d = $r->validate(['phone' => 'required|string', 'password' => 'required|string']);
        $u = User::where('phone', $d['phone'])->first();
        abort_unless($u && Hash::check($d['password'], $u->password), 422, 'invalid_credentials');
        return response()->json(['token' => $u->createToken('app')->plainTextToken, 'user' => $this->out($u)]);
    }

    public function me(Request $r)
    {
        return response()->json($this->out($r->user()));
    }

    private function out(User $u): array
    {
        return ['id' => $u->id, 'name' => $u->name, 'phone' => $u->phone];
    }
}
