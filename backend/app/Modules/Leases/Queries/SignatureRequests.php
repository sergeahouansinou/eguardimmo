<?php

declare(strict_types=1);

namespace App\Modules\Leases\Queries;

use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Shared\Tenancy\AcrossOrganizations;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Str;

/**
 * Demandes de signature d'un bail, dans l'organisation courante.
 */
final readonly class SignatureRequests
{
    /**
     * @return list<LeaseSignatureRequest>
     */
    public function ofLease(string $leaseId): array
    {
        return array_values(LeaseSignatureRequest::query()->where('lease_id', $leaseId)->orderByDesc('created_at')->orderByDesc('id')->get()->all());
    }

    public function findOfLease(string $leaseId, string $id): ?LeaseSignatureRequest
    {
        return Str::isUuid($id) ? LeaseSignatureRequest::query()->where('lease_id', $leaseId)->whereKey($id)->first() : null;
    }

    /**
     * Demandes encore ouvertes d'un bail, verrouillées ; lues hors organisation courante car le bail peut être écrit depuis une tâche sans contexte.
     *
     * @return Collection<int, LeaseSignatureRequest>
     */
    public function pendingOfLease(string $organizationId, string $leaseId): Collection
    {
        return AcrossOrganizations::query(LeaseSignatureRequest::class)
            ->where('organization_id', $organizationId)
            ->where('lease_id', $leaseId)
            ->where('status', SignatureRequestStatus::Pending->value)
            ->lockForUpdate()
            ->get();
    }

    /**
     * Organisations ayant au moins une demande ouverte échue : la tâche d'expiration travaille ensuite organisation par organisation.
     *
     * @return list<string>
     */
    public function organizationsWithExpired(CarbonImmutable $now): array
    {
        return array_values(array_map(strval(...), AcrossOrganizations::query(LeaseSignatureRequest::class)
            ->where('status', SignatureRequestStatus::Pending->value)
            ->where('expires_at', '<=', $now)
            ->distinct()
            ->pluck('organization_id')
            ->all()));
    }
}
