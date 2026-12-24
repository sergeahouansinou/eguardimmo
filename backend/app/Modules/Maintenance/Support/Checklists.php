<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Support;

use App\Modules\Maintenance\Models\MaintenancePlanItem;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Insertion en lot (30 points au plus) : aucun événement Eloquent n'est émis, l'organisation courante est posée ici.
 */
final readonly class Checklists
{
    public function __construct(private CurrentOrganization $contexte) {}

    /**
     * @param  list<string>  $libelles
     */
    public function forPlan(string $planId, array $libelles): void
    {
        $this->insert('maintenance_plan_items', 'maintenance_plan_id', $planId, $libelles);
    }

    /**
     * Copie la liste modèle du plan dans l'intervention, dans l'ordre.
     */
    public function copyToIntervention(string $planId, string $interventionId): void
    {
        $libelles = MaintenancePlanItem::query()->where('maintenance_plan_id', $planId)->orderBy('position')->pluck('label')->all();

        $this->insert('intervention_checklist_items', 'intervention_id', $interventionId, array_values(array_map(strval(...), $libelles)));
    }

    /**
     * @param  list<string>  $libelles
     */
    private function insert(string $table, string $parent, string $parentId, array $libelles): void
    {
        if ($libelles === []) {
            return;
        }

        $organisation = $this->contexte->id();
        $maintenant = now()->format('Y-m-d H:i:s.u');
        $lignes = [];

        foreach ($libelles as $position => $libelle) {
            $lignes[] = [
                'id' => (string) Str::uuid7(),
                'organization_id' => $organisation,
                $parent => $parentId,
                'position' => $position + 1,
                'label' => $libelle,
                'created_at' => $maintenant,
                'updated_at' => $maintenant,
            ];
        }

        DB::table($table)->insert($lignes);
    }
}
