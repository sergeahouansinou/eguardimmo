<?php

declare(strict_types=1);

namespace App\Modules\Identity\PublicApi;

use App\Modules\Identity\Actions\ConsumeOwnerInvitation;
use App\Modules\Identity\Actions\ConsumeTenantInvitation;
use App\Modules\Identity\Actions\DeclineAccountInvitation;
use App\Modules\Identity\Data\AccountInvitationData;
use App\Modules\Identity\Data\OwnerInvitationData;
use App\Modules\Identity\Data\TenantInvitationData;
use App\Modules\Identity\Enums\AccountInvitationKind;
use App\Modules\Identity\Queries\OwnerInvitations as OwnerQueries;
use App\Modules\Identity\Queries\ReceivedInvitations;

/**
 * Invitations locataire et propriétaire reçues par un compte, désignées par leur identifiant (jamais par leur jeton, qui n'est
 * pas relisible). Seule l'adresse confirmée du compte ouvre l'accès : toute autre invitation se comporte comme inexistante.
 */
final readonly class AccountInvitations
{
    public function __construct(
        private ReceivedInvitations $recues,
        private OwnerQueries $donneesProprietaire,
        private ConsumeTenantInvitation $locataires,
        private ConsumeOwnerInvitation $proprietaires,
        private DeclineAccountInvitation $refus,
    ) {}

    /**
     * Invitations en attente, et celles échues depuis moins de trente jours. Vide si l'adresse n'est pas confirmée.
     *
     * @return list<AccountInvitationData>
     */
    public function receivedBy(string $userId): array
    {
        $email = $this->recues->verifiedEmail($userId);

        return $email === null ? [] : $this->recues->forEmail($email);
    }

    public function find(string $userId, string $id): ?AccountInvitationData
    {
        $email = $this->recues->verifiedEmail($userId);

        if ($email === null) {
            return null;
        }

        $locataire = $this->recues->tenant($id, $email);

        if ($locataire !== null) {
            return $this->recues->tenantData($locataire);
        }

        $proprietaire = $this->recues->owner($id, $email);

        return $proprietaire === null ? null : $this->recues->ownerData($proprietaire);
    }

    public function previewOwner(string $userId, string $id): OwnerInvitationData
    {
        return $this->donneesProprietaire->data($this->proprietaires->checkById($userId, $id));
    }

    /**
     * À appeler dans une transaction qui pose aussi le rattachement de la partie.
     */
    public function consumeTenant(string $userId, string $id, bool $consent): TenantInvitationData
    {
        return $this->locataires->handleById($userId, $id, $consent);
    }

    /**
     * À appeler hors transaction, avant `consumeOwner()` : l'essai est compté même si la suite échoue.
     */
    public function verifyOwnerCode(string $userId, string $id, #[\SensitiveParameter] string $code): void
    {
        $this->proprietaires->verifyCodeById($userId, $id, $code);
    }

    /**
     * À appeler dans une transaction qui pose aussi l'accès.
     */
    public function consumeOwner(string $userId, string $id, #[\SensitiveParameter] string $code, bool $consent): OwnerInvitationData
    {
        return $this->proprietaires->handleById($userId, $id, $code, $consent);
    }

    public function decline(string $userId, AccountInvitationKind $kind, string $id): void
    {
        $this->refus->handle($kind, $userId, $id);
    }
}
