<?php

declare(strict_types=1);

namespace App\Modules\Identity\PublicApi;

use App\Modules\Identity\Http\Middleware\EnsureRecentReauthentication;
use Illuminate\Http\Request;

/**
 * Méthode par laquelle la session ou le jeton courant a prouvé sa présence récemment, pour la figer dans un journal de preuve :
 * `totp`, `recovery_code`, `password` ou `provider` ; null sans preuve récente.
 */
final readonly class ReauthenticationMethods
{
    public function of(Request $request): ?string
    {
        return EnsureRecentReauthentication::method($request);
    }
}
