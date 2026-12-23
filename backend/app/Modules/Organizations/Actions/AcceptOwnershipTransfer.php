<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Identity\Enums\PasswordCheck;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\PublicApi\AccountPasswords;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\MemberStatus;
use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Modules\Organizations\Enums\ScopeType;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Models\OrganizationOwnershipTransfer;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use SensitiveParameter;

final readonly class AcceptOwnershipTransfer
{
    public function __construct(
        private OwnershipTransfers $transferts,
        private AccountPasswords $motsDePasse,
        private ExpireOwnershipTransfers $expiration,
        private CloseOwnershipTransfer $cloture,
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    /**
     * Le mot de passe est vérifié avant tout examen de l'état : un transfert d'autrui reste un 404, et un rejeu d'un transfert déjà
     * accepté par le même compte renvoie le même résultat sans rien refaire. Le titulaire passe administrateur, le destinataire
     * titulaire, dans une seule transaction qui verrouille l'organisation puis les deux membres.
     */
    public function handle(User $compte, string $id, #[SensitiveParameter] string $motDePasse, ?string $ip): OrganizationOwnershipTransfer
    {
        $transfert = $this->transferts->forRecipient($compte->id, $id) ?? throw ErrorCode::OwnershipTransferNotFound->problem();

        match ($this->motsDePasse->verify($compte->id, $motDePasse, 'ownership_transfer', $ip)) {
            PasswordCheck::Valid => null,
            PasswordCheck::NotSet => throw ErrorCode::OwnershipTransferPasswordUnavailable->problem(),
            PasswordCheck::Invalid => throw ErrorCode::OwnershipTransferPasswordInvalid->problem(),
        };

        if ($transfert->status === OwnershipTransferStatus::Pending && $transfert->expires_at->isPast()) {
            $this->expiration->expire($transfert);
            throw ErrorCode::OwnershipTransferExpired->problem();
        }

        return $this->contexte->run($transfert->organization_id, fn (): OrganizationOwnershipTransfer => DB::transaction(function () use ($transfert, $compte): OrganizationOwnershipTransfer {
            $organisation = Organization::query()->whereKey($transfert->organization_id)->lockForUpdate()->firstOrFail();
            $verrouille = OrganizationOwnershipTransfer::query()->whereKey($transfert->id)->lockForUpdate()->firstOrFail();

            if ($verrouille->status === OwnershipTransferStatus::Accepted) {
                return $verrouille;
            }

            if ($verrouille->status !== OwnershipTransferStatus::Pending) {
                throw ErrorCode::OwnershipTransferNotPending->problem();
            }

            if ($verrouille->expires_at->isPast()) {
                throw ErrorCode::OwnershipTransferExpired->problem();
            }

            if ($organisation->isSuspended()) {
                throw ErrorCode::OrganizationSuspended->problem();
            }

            if (! $compte->hasConfirmedTwoFactor()) {
                throw ErrorCode::TwoFactorRequired->problem();
            }

            [$titulaire, $nouveau] = $this->membres($verrouille);

            if ($titulaire->role !== MemberRole::Owner || $titulaire->status !== MemberStatus::Active || $titulaire->user_id !== $verrouille->from_user_id
                || $nouveau->status !== MemberStatus::Active || $nouveau->user_id !== $compte->id || $nouveau->role === MemberRole::Owner) {
                throw ErrorCode::OwnershipTransferStale->problem();
            }

            $titulaire->forceFill(['role' => MemberRole::Admin])->save();
            $nouveau->forceFill(['role' => MemberRole::Owner, 'scope_type' => ScopeType::All, 'scope_property_ids' => null])->save();

            $this->audit->handle('organizations.ownership_transfer.roles_swapped', actorId: $compte->id, metadata: [
                'transfer_id' => $verrouille->id,
                'former_owner_member_id' => $titulaire->id,
                'new_owner_member_id' => $nouveau->id,
            ], subject: $organisation);

            $this->cloture->handle($verrouille, OwnershipTransferStatus::Accepted, $compte->id);

            return $verrouille;
        }));
    }

    /**
     * @return array{OrganizationMember, OrganizationMember} titulaire d'origine, destinataire ; verrouillés dans l'ordre des identifiants
     */
    private function membres(OrganizationOwnershipTransfer $transfert): array
    {
        $lignes = OrganizationMember::query()
            ->whereIn('id', [$transfert->from_member_id, $transfert->to_member_id])
            ->orderBy('id')
            ->lockForUpdate()
            ->get()
            ->keyBy('id');

        $titulaire = $lignes->get($transfert->from_member_id);
        $nouveau = $lignes->get($transfert->to_member_id);

        if (! $titulaire instanceof OrganizationMember || ! $nouveau instanceof OrganizationMember) {
            throw ErrorCode::OwnershipTransferStale->problem();
        }

        return [$titulaire, $nouveau];
    }
}
