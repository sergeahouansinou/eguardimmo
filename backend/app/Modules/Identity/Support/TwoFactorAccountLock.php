<?php

declare(strict_types=1);

namespace App\Modules\Identity\Support;

use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Models\User;

/**
 * À appeler dans une transaction : verrouille le compte et le relit, pour qu'aucune écriture ne parte d'un modèle chargé avant une activation ou une désactivation concurrente.
 * Un opérateur actif gère son second facteur sur le serveur seulement (ADR 0004), même avec un jeton mobile.
 */
final class TwoFactorAccountLock
{
    public static function acquire(User $user): User
    {
        $compte = User::query()->whereKey($user->id)->lockForUpdate()->firstOrFail();

        if ($compte->operator()->whereNull('revoked_at')->exists()) {
            throw ErrorCode::OperatorTwoFactorServerOnly->problem();
        }

        return $compte;
    }
}
