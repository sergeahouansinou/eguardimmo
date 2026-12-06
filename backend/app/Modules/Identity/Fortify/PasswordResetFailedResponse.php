<?php

declare(strict_types=1);

namespace App\Modules\Identity\Fortify;

use Illuminate\Validation\ValidationException;
use Laravel\Fortify\Contracts\FailedPasswordResetResponse;

/**
 * Même réponse pour une adresse inconnue et un lien invalide : la route ne dit pas si le compte existe.
 */
final class PasswordResetFailedResponse implements FailedPasswordResetResponse
{
    public function toResponse($request): never
    {
        throw ValidationException::withMessages(['email' => [__('passwords.token')]]);
    }
}
