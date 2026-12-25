<?php

declare(strict_types=1);

namespace App\Modules\Identity\Support;

use App\Modules\Identity\Models\User;

final class PasswordFingerprint
{
    public static function of(User $user): string
    {
        return hash_hmac('sha256', (string) $user->password, (string) config('app.key'));
    }
}
