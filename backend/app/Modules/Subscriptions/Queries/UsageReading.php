<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Queries;

use App\Modules\Subscriptions\Enums\Feature;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Facades\DB;

/**
 * Faits de consommation d'une organisation (ADR 0005, amendement du 2026-12-12) : lecture seule, en SQL, de chaque table sous son
 * `organization_id`. Chaque compteur reprend le filtre de la fermeture que le module propriétaire passe à `Entitlements::assertWithin`.
 */
final class UsageReading
{
    /**
     * @return int|null null pour une fonction à quota sans donnée à compter (signatures : aucun module ne les produit encore)
     */
    public function of(Feature $fonction, string $organizationId): ?int
    {
        return match ($fonction) {
            Feature::Properties => $this->properties($organizationId),
            Feature::Tenants => $this->tenants($organizationId),
            Feature::Leases => $this->leases($organizationId),
            Feature::Inspections => $this->inspections($organizationId),
            Feature::Storage => $this->storageBytes($organizationId),
            Feature::Users => $this->users($organizationId),
            default => null,
        };
    }

    public function properties(string $organizationId): int
    {
        return $this->table('units', $organizationId)->whereNull('archived_at')->count();
    }

    public function leases(string $organizationId): int
    {
        return $this->table('leases', $organizationId)->whereNull('archived_at')->count();
    }

    public function inspections(string $organizationId): int
    {
        return $this->table('inspections', $organizationId)->count();
    }

    public function users(string $organizationId): int
    {
        return $this->table('organization_members', $organizationId)->whereNull('deleted_at')->count();
    }

    /**
     * Personnes distinctes portant le rôle locataire, aujourd'hui ou plus tard, sur un bail brouillon ou signé non archivé.
     */
    public function tenants(string $organizationId): int
    {
        return DB::table('lease_parties')
            ->join('leases', fn ($jointure) => $jointure->on('leases.id', '=', 'lease_parties.lease_id')->on('leases.organization_id', '=', 'lease_parties.organization_id'))
            ->where('lease_parties.organization_id', $organizationId)
            ->where('lease_parties.role', 'tenant')
            ->where(fn (Builder $e) => $e->whereNull('lease_parties.valid_to')->orWhere('lease_parties.valid_to', '>', now()->toDateString()))
            ->whereNull('leases.archived_at')
            ->whereIn('leases.status', ['draft', 'signed'])
            ->distinct()
            ->count('lease_parties.party_id');
    }

    public function storageBytes(string $organizationId): int
    {
        return (int) $this->table('stored_files', $organizationId)->sum('size_bytes');
    }

    private function table(string $table, string $organizationId): Builder
    {
        return DB::table($table)->where("{$table}.organization_id", $organizationId);
    }
}
