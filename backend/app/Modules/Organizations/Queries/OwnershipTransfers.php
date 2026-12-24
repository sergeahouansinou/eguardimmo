<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Queries;

use App\Modules\Organizations\Data\OwnershipTransferData;
use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Models\OrganizationOwnershipTransfer;
use App\Modules\Organizations\Support\OrganizationLogo;
use App\Shared\Tenancy\AcrossOrganizations;
use Carbon\CarbonImmutable;
use Illuminate\Support\Carbon;

final class OwnershipTransfers
{
    public const int FENETRE_JOURS = 30;

    /**
     * Seule lecture hors contexte d'organisation : le destinataire ne connaît que l'identifiant du transfert, et ne lit que les siens.
     */
    public function forRecipient(string $userId, string $id): ?OrganizationOwnershipTransfer
    {
        return AcrossOrganizations::query(OrganizationOwnershipTransfer::class)
            ->whereKey($id)
            ->where('to_user_id', $userId)
            ->first();
    }

    /**
     * Lecture ouverte au destinataire et au titulaire d'origine, jamais à un tiers.
     */
    public function forParticipant(string $userId, string $id): ?OrganizationOwnershipTransfer
    {
        return AcrossOrganizations::query(OrganizationOwnershipTransfer::class)
            ->whereKey($id)
            ->where(fn ($requete) => $requete->where('to_user_id', $userId)->orWhere('from_user_id', $userId))
            ->first();
    }

    /**
     * @return list<OrganizationOwnershipTransfer>
     */
    public function listForParticipant(string $userId): array
    {
        return array_values(AcrossOrganizations::query(OrganizationOwnershipTransfer::class)
            ->where(fn ($requete) => $requete->where('to_user_id', $userId)->orWhere('from_user_id', $userId))
            ->where(fn ($requete) => $requete
                ->where('status', OwnershipTransferStatus::Pending)
                ->orWhere('responded_at', '>=', Carbon::now()->subDays(self::FENETRE_JOURS)))
            ->orderByDesc('initiated_at')
            ->get()
            ->all());
    }

    /**
     * Dernier transfert de l'organisation courante.
     */
    public function latest(): ?OrganizationOwnershipTransfer
    {
        return OrganizationOwnershipTransfer::query()->orderByDesc('initiated_at')->first();
    }

    public function pending(bool $lock = false): ?OrganizationOwnershipTransfer
    {
        $requete = OrganizationOwnershipTransfer::query()->where('status', OwnershipTransferStatus::Pending);

        return ($lock ? $requete->lockForUpdate() : $requete)->first();
    }

    /**
     * @return list<OrganizationOwnershipTransfer>
     */
    public function overdue(int $limit): array
    {
        return array_values(AcrossOrganizations::query(OrganizationOwnershipTransfer::class)
            ->where('status', OwnershipTransferStatus::Pending)
            ->where('expires_at', '<=', Carbon::now())
            ->orderBy('expires_at')
            ->limit($limit)
            ->get()
            ->all());
    }

    /**
     * @param  list<OrganizationOwnershipTransfer>  $transferts
     * @return list<OwnershipTransferData>
     */
    public function data(array $transferts): array
    {
        if ($transferts === []) {
            return [];
        }

        $organisations = Organization::query()->whereIn('id', array_map(fn (OrganizationOwnershipTransfer $t): string => $t->organization_id, $transferts))->get()->keyBy('id');
        $membres = AcrossOrganizations::query(OrganizationMember::class)->withTrashed()
            ->whereIn('id', [...array_map(fn (OrganizationOwnershipTransfer $t): string => $t->from_member_id, $transferts), ...array_map(fn (OrganizationOwnershipTransfer $t): string => $t->to_member_id, $transferts)])
            ->get()
            ->keyBy('id');

        return array_map(function (OrganizationOwnershipTransfer $transfert) use ($organisations, $membres): OwnershipTransferData {
            $organisation = $organisations->get($transfert->organization_id);
            $origine = $membres->get($transfert->from_member_id);
            $cible = $membres->get($transfert->to_member_id);

            return new OwnershipTransferData(
                $transfert->id,
                $transfert->organization_id,
                $organisation instanceof Organization ? $organisation->name : '',
                $organisation instanceof Organization ? OrganizationLogo::url($organisation->id, $organisation->logo_file_id) : null,
                $transfert->from_user_id,
                $origine instanceof OrganizationMember ? trim($origine->first_name.' '.$origine->last_name) : '',
                $origine instanceof OrganizationMember ? $origine->email : '',
                $transfert->to_user_id,
                $cible instanceof OrganizationMember ? trim($cible->first_name.' '.$cible->last_name) : '',
                $cible instanceof OrganizationMember ? $cible->email : '',
                $transfert->effectiveStatus(),
                $transfert->reason,
                $transfert->refusal_reason,
                CarbonImmutable::instance($transfert->initiated_at),
                CarbonImmutable::instance($transfert->expires_at),
                $transfert->responded_at === null ? null : CarbonImmutable::instance($transfert->responded_at),
            );
        }, $transferts);
    }
}
