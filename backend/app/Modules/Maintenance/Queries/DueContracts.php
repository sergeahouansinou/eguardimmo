<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Maintenance\Enums\ContractStatus;
use App\Modules\Maintenance\Models\SupplierContract;
use App\Shared\Tenancy\AcrossOrganizations;
use Carbon\CarbonImmutable;

final readonly class DueContracts
{
    /**
     * @return list<string>
     */
    public function organizations(CarbonImmutable $jour): array
    {
        return array_values(array_map(strval(...), AcrossOrganizations::query(SupplierContract::class)
            ->where('status', ContractStatus::Active->value)
            ->where('ends_on', '<', $jour->toDateString())
            ->distinct()->orderBy('organization_id')->pluck('organization_id')->all()));
    }

    /**
     * Sous le contexte d'une organisation.
     *
     * @return list<string>
     */
    public function ids(CarbonImmutable $jour): array
    {
        return array_values(array_map(strval(...), SupplierContract::query()
            ->where('status', ContractStatus::Active->value)
            ->where('ends_on', '<', $jour->toDateString())
            ->orderBy('id')->limit(200)->pluck('id')->all()));
    }
}
