<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\MemberStatus;
use App\Modules\Organizations\Enums\OwnershipTransferEventKind;
use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Modules\Organizations\Events\OwnershipTransferInitiated;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Models\OrganizationOwnershipTransfer;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use App\Modules\Organizations\Support\OwnershipTransferJournal;
use App\Shared\Audit\RecordAudit;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

final readonly class InitiateOwnershipTransfer
{
    public const int VALIDITE_JOURS = 7;

    public function __construct(
        private OwnershipTransfers $transferts,
        private ExpireOwnershipTransfers $expiration,
        private OwnershipTransferJournal $journal,
        private RecordAudit $audit,
    ) {}

    public function handle(Organization $organisation, OrganizationMember $titulaire, string $destinataireId, ?string $motif): OrganizationOwnershipTransfer
    {
        $enCours = $this->transferts->pending();

        if ($enCours !== null) {
            $this->expiration->expire($enCours);
        }

        try {
            return DB::transaction(function () use ($organisation, $titulaire, $destinataireId, $motif): OrganizationOwnershipTransfer {
                Organization::query()->whereKey($organisation->id)->lockForUpdate()->firstOrFail();

                $auteur = OrganizationMember::query()->whereKey($titulaire->id)->lockForUpdate()->first();

                if ($auteur === null || $auteur->role !== MemberRole::Owner || $auteur->status !== MemberStatus::Active || $auteur->user_id === null) {
                    throw ErrorCode::RoleForbidden->problem();
                }

                if ($this->transferts->pending(lock: true) !== null) {
                    throw ErrorCode::OwnershipTransferAlreadyOpen->problem();
                }

                $cible = OrganizationMember::query()->whereKey($destinataireId)->lockForUpdate()->first();

                if ($cible === null || $cible->id === $auteur->id || $cible->status !== MemberStatus::Active || $cible->user_id === null || $cible->role === MemberRole::Owner) {
                    throw ErrorCode::OwnershipTransferRecipientInvalid->problem();
                }

                $compte = User::query()->find($cible->user_id);

                if ($compte === null || ! $compte->hasConfirmedTwoFactor()) {
                    throw ErrorCode::OwnershipTransferRecipientTwoFactorRequired->problem();
                }

                $maintenant = now();
                $transfert = OrganizationOwnershipTransfer::query()->create([
                    'from_member_id' => $auteur->id,
                    'to_member_id' => $cible->id,
                    'from_user_id' => $auteur->user_id,
                    'to_user_id' => $cible->user_id,
                    'status' => OwnershipTransferStatus::Pending,
                    'reason' => $motif,
                    'initiated_at' => $maintenant,
                    'expires_at' => $maintenant->copy()->addDays(self::VALIDITE_JOURS),
                ]);

                $this->journal->record($transfert, OwnershipTransferEventKind::Initiated, $auteur->user_id);
                $this->audit->handle('organizations.ownership_transfer.initiated', actorId: $auteur->user_id, metadata: ['transfer_id' => $transfert->id, 'to_member_id' => $cible->id], subject: $transfert);

                OwnershipTransferInitiated::dispatch($transfert->id, $transfert->organization_id, $cible->user_id);

                return $transfert;
            });
        } catch (UniqueConstraintViolationException) {
            throw ErrorCode::OwnershipTransferAlreadyOpen->problem();
        }
    }
}
