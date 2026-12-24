<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

use App\Modules\Properties\Data\UnitData;

/**
 * Noms et dates de maintenance lus une fois pour toute une page d'équipements.
 */
final readonly class EquipmentLookups
{
    /**
     * @param  array<string, string>  $properties  nom par identifiant de bien
     * @param  array<string, UnitData>  $units
     * @param  array<string, string>  $lastMaintenance  date de la dernière intervention terminée, par équipement
     * @param  array<string, string>  $nextMaintenance  prochaine échéance des plans actifs, par équipement
     * @param  array<string, list<array{id: string, reference: string, title: string, status: string, due_on: string|null, reported_on: string}>>  $interventions
     */
    public function __construct(
        public array $properties,
        public array $units,
        public array $lastMaintenance,
        public array $nextMaintenance,
        public array $interventions = [],
    ) {}
}
