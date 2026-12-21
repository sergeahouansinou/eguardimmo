<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Models\User;
use Illuminate\Auth\Events\PasswordReset;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Str;
use SensitiveParameter;

final readonly class ConfirmPasswordReset
{
    public function __construct(private ResetPassword $reset) {}

    public function handle(string $email, #[SensitiveParameter] string $token, #[SensitiveParameter] string $password): bool
    {
        $statut = Password::broker(config('fortify.passwords'))->reset(
            ['email' => Str::lower(trim($email)), 'token' => $token, 'password' => $password],
            function (User $user, string $motDePasse): void {
                $this->reset->handle($user, $motDePasse);
                event(new PasswordReset($user));
            },
        );

        return $statut === Password::PASSWORD_RESET;
    }
}
