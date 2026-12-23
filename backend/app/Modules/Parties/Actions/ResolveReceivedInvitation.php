<?php

declare(strict_types=1);

namespace App\Modules\Parties\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Parties\Data\ReceivedInvitationData;
use App\Modules\Parties\Enums\ErrorCode;
use App\Modules\Parties\Queries\ReceivedInvitations;

final readonly class ResolveReceivedInvitation
{
    public function __construct(private ReceivedInvitations $recues) {}

    /**
     * Une invitation inconnue, adressée à une autre adresse ou déjà traitée répond la même erreur.
     */
    public function handle(User $user, string $id): ReceivedInvitationData
    {
        return $this->recues->find($user, $id) ?? throw ErrorCode::ReceivedInvitationNotFound->problem();
    }
}
