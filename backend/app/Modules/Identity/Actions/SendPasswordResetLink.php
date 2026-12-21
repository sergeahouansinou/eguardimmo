<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Str;

final readonly class SendPasswordResetLink
{
    public function handle(string $email): void
    {
        $statut = Password::broker(config('fortify.passwords'))->sendResetLink(['email' => Str::lower(trim($email))]);

        // Sans compte, aucun jeton n'est haché : ce calcul factice égalise le temps de réponse.
        if ($statut !== Password::RESET_LINK_SENT) {
            Hash::make(Str::random(40));
        }
    }
}
