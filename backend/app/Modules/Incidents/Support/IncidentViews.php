<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Support;

use App\Modules\Incidents\Data\IncidentViewData;
use App\Modules\Incidents\Data\PersonData;
use App\Modules\Incidents\Data\UnitSummaryData;
use App\Modules\Incidents\Models\Incident;
use App\Modules\Incidents\Models\IncidentTask;
use App\Modules\Organizations\PublicApi\MembershipDirectory;
use App\Modules\Properties\Data\UnitData;
use App\Modules\Properties\PublicApi\UnitDirectory;

/**
 * Représentation des incidents avec leurs libellés (lot, déclarant, nombre de tâches), en un nombre de requêtes constant.
 */
final readonly class IncidentViews
{
    public function __construct(
        private UnitDirectory $lots,
        private MembershipDirectory $adhesions,
    ) {}

    /**
     * @param  list<Incident>  $incidents
     * @return list<IncidentViewData>
     */
    public function of(array $incidents): array
    {
        if ($incidents === []) {
            return [];
        }

        $lots = $this->lots->findMany(array_values(array_unique(array_map(fn (Incident $i): string => $i->unit_id, $incidents))));
        $equipe = $this->team();
        $taches = IncidentTask::query()->toBase()
            ->whereIn('incident_id', array_map(fn (Incident $i): string => $i->id, $incidents))
            ->selectRaw('incident_id, COUNT(*) AS total')
            ->groupBy('incident_id')
            ->pluck('total', 'incident_id');

        return array_map(fn (Incident $i): IncidentViewData => new IncidentViewData(
            id: $i->id,
            status: $i->status,
            priority: $i->priority,
            description: $i->description,
            zone: $i->zone,
            element: $i->element,
            condition: $i->condition,
            conditionNote: $i->condition_note,
            inspectionId: $i->inspection_id,
            inspectionElementId: $i->inspection_element_id,
            unitId: $i->unit_id,
            unit: isset($lots[$i->unit_id]) ? self::unit($lots[$i->unit_id]) : null,
            leaseId: $i->lease_id,
            reporter: self::person($i->reported_by_user_id, $equipe),
            reportedOn: $i->reported_on->toDateString(),
            resolvedOn: $i->resolved_on?->toDateString(),
            taskCount: (int) ($taches[$i->id] ?? 0),
            lockVersion: $i->lock_version,
            createdAt: $i->created_at,
        ), $incidents);
    }

    /**
     * @return array<string, string> nom des membres actifs par identifiant de compte
     */
    public function team(): array
    {
        $equipe = [];

        foreach ($this->adhesions->activeTeam() as $membre) {
            $equipe[$membre->userId] = trim("{$membre->firstName} {$membre->lastName}");
        }

        return $equipe;
    }

    /**
     * Un ancien membre, ou un membre sans nom, n'a pas de nom à afficher : null.
     *
     * @param  array<string, string>  $equipe
     */
    public static function person(?string $id, array $equipe): ?PersonData
    {
        return $id === null || ($equipe[$id] ?? '') === '' ? null : new PersonData($id, $equipe[$id]);
    }

    public static function unit(UnitData $lot): UnitSummaryData
    {
        return new UnitSummaryData($lot->id, $lot->reference, $lot->propertyName, $lot->address['city']);
    }
}
