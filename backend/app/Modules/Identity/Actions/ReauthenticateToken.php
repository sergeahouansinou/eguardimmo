<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Data\ReauthenticationData;
use App\Modules\Identity\Data\TokenReauthenticationData;
use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Http\Middleware\EnsureRecentReauthentication;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\TokenReauthenticationProof;
use App\Shared\Audit\RecordAudit;

final readonly class ReauthenticateToken
{
    public function __construct(
        private ConfirmAccountOwnership $propriete,
        private RecordAudit $audit,
    ) {}

    /**
     * Toujours une preuve fraîche : aucune preuve récente de la session n'est reprise, et un code TOTP déjà consommé est refusé.
     */
    public function handle(User $user, PersonalAccessToken $jeton, ReauthenticationData $preuve): TokenReauthenticationData
    {
        $methode = $this->propriete->prove($user, $preuve, jeton: true, contexte: 'token_reauthentication');

        if ($methode === null) {
            throw ErrorCode::ReauthenticationInvalid->problem();
        }

        $instant = TokenReauthenticationProof::record($jeton, $methode);
        $this->audit->handle('auth.reauthentication.succeeded', $user->id, ['channel' => 'mobile', 'method' => $methode, 'token_id' => $jeton->id]);

        return new TokenReauthenticationData($methode, $instant, $instant->addMinutes(EnsureRecentReauthentication::windowMinutes()));
    }
}
