<?php

declare(strict_types=1);

namespace App\Modules\Leases\Legacy;

use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Queries\UnitOccupations;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use stdClass;

/**
 * Reprise des baux (`user_announce`, ADR 0009), dans l'ordre historique de leur création.
 */
final readonly class ImportLeases
{
    private const string SOURCE = 'user_announce';

    public function __construct(
        private CurrentOrganization $organisation,
        private PlanLegacyLease $plans,
        private WriteLegacyLease $ecriture,
        private UnitOccupations $occupations,
    ) {}

    public function handle(LegacyImport $import): void
    {
        /** @var list<stdClass> $lignes */
        $lignes = $import->source(self::SOURCE)->orderBy('id')->get()->all();
        $voisinage = LegacyLeaseSchedule::of($lignes);

        usort($lignes, fn (stdClass $a, stdClass $b): int => [$this->createdOn($a), $a->id] <=> [$this->createdOn($b), $b->id]);

        foreach ($lignes as $ligne) {
            $this->import($import, $ligne, $voisinage);
        }
    }

    private function import(LegacyImport $import, stdClass $ligne, LegacyLeaseSchedule $voisinage): void
    {
        $id = (int) $ligne->id;
        $agence = $ligne->agency_id ?? $import->source('announces')->where('id', $ligne->announce_id)->value('agency_id');
        $organisation = $agence === null ? null : $import->find('agencies', (int) $agence, 'organization');

        if ($organisation === null) {
            $import->reject(self::SOURCE, $id, 'lease', 'Agence non reprise.');

            return;
        }

        $this->organisation->run($organisation, fn (): ?string => $import->once(self::SOURCE, $id, 'lease', function () use ($import, $ligne, $voisinage, $id): ?string {
            $plan = $this->plans->handle($import, $ligne, $voisinage);

            if (is_string($plan)) {
                return $import->reject(self::SOURCE, $id, 'lease', $plan);
            }

            $bail = $this->ecriture->handle($plan, $id);

            foreach (array_unique($plan->anomalies) as $anomalie) {
                $import->anomaly(self::SOURCE, $id, $anomalie);
            }

            if ($plan->status !== LeaseStatus::Cancelled && $this->overlaps($plan, $bail)) {
                $import->anomaly(self::SOURCE, $id, 'Lot occupé en même temps par un autre bail repris.');
            }

            return $bail;
        }));
    }

    private function overlaps(LegacyLeasePlan $plan, string $bail): bool
    {
        foreach ($this->occupations->of([$plan->unitId], $bail) as $autre) {
            if ($this->occupations->overlap($plan->startsOn, $plan->endsOn, $autre['from'], $autre['to'])) {
                return true;
            }
        }

        return false;
    }

    private function createdOn(stdClass $ligne): CarbonImmutable
    {
        return LegacyValues::moment($ligne->created_at)
            ?? LegacyValues::moment($ligne->start_date)
            ?? LegacyValues::moment($ligne->enter_date)
            ?? CarbonImmutable::createFromTimestamp(0);
    }
}
