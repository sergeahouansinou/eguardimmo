<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Queries;

use App\Modules\Inspections\Data\InspectionSummaryData;
use App\Modules\Inspections\Models\Inspection;
use App\Modules\Inspections\Support\Signatories;
use App\Shared\Tenancy\CurrentOrganization;

final readonly class InspectionSummaries
{
    public function __construct(private CurrentOrganization $organisation) {}

    /**
     * @return list<InspectionSummaryData>
     */
    public function all(): array
    {
        $this->organisation->id();

        return array_values(Inspection::query()->withCount('elements')
            ->orderByDesc('performed_on')->orderByDesc('id')
            ->get()
            ->map(fn (Inspection $etat): InspectionSummaryData => new InspectionSummaryData(
                $etat->id,
                $etat->lease_id,
                $etat->kind,
                $etat->performed_on->toDateString(),
                $etat->performed_by,
                Signatories::signedCount($etat->signatories),
                $etat->published_at?->toDateString(),
                $etat->created_by_user_id,
                $etat->reference,
                $etat->status(),
                (int) $etat->elements_count,
                $etat->exit_matches_entry,
            ))
            ->all());
    }
}
