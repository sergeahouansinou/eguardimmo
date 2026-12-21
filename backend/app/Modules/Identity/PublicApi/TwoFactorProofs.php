<?php

declare(strict_types=1);

namespace App\Modules\Identity\PublicApi;

use App\Modules\Identity\Data\TwoFactorProofData;
use App\Modules\Identity\Http\Middleware\EnsureRecentReauthentication;
use Illuminate\Http\Request;

/**
 * Preuve 2FA récente de la session ou du jeton courant, pour figer la méthode et l'heure dans une preuve de décision (ADR 0032). Le mot de
 * passe ne vaut jamais ici ; une session sans méthode connue n'a pas de preuve.
 */
final readonly class TwoFactorProofs
{
    public function recent(Request $request): ?TwoFactorProofData
    {
        $methode = EnsureRecentReauthentication::twoFactorMethod($request);
        $instant = EnsureRecentReauthentication::twoFactorConfirmedAt($request);

        return $methode !== null && $instant !== null ? new TwoFactorProofData($methode, $instant) : null;
    }
}
