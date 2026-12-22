<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Maintenance\Data\EquipmentFilters;
use App\Modules\Maintenance\Data\EquipmentLookups;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Enums\InterventionStatus;
use App\Modules\Maintenance\Models\Equipment;
use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Maintenance\Models\MaintenancePlan;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Database\LikePattern;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Pagination\Cursor;
use Illuminate\Pagination\CursorPaginator;
use Illuminate\Support\Str;

final readonly class Equipments
{
    private const int INTERVENTIONS_RECENTES = 20;

    public function __construct(private UnitDirectory $lots) {}

    /**
     * Par curseur, tri par identifiant UUID v7 décroissant, sous le contexte de l'organisation.
     *
     * @return CursorPaginator<int, Equipment>
     */
    public function page(EquipmentFilters $filtres): CursorPaginator
    {
        return Equipment::query()
            ->when($filtres->status !== null, fn (Builder $q) => $q->where('status', $filtres->status?->value))
            ->when($filtres->category !== null, fn (Builder $q) => $q->where('category', $filtres->category?->value))
            ->when($filtres->search !== null, function (Builder $q) use ($filtres): void {
                $motif = LikePattern::contains((string) $filtres->search);
                $q->where(fn (Builder $groupe) => $groupe
                    ->whereRaw("LOWER(name) LIKE ? ESCAPE '!'", [$motif])
                    ->orWhereRaw("LOWER(brand) LIKE ? ESCAPE '!'", [$motif])
                    ->orWhereRaw("LOWER(reference) LIKE ? ESCAPE '!'", [$motif]));
            })
            ->orderByDesc('id')
            ->cursorPaginate($filtres->perPage, cursor: $filtres->cursor === null ? null : Cursor::fromEncoded($filtres->cursor));
    }

    public function get(string $id): Equipment
    {
        return (Str::isUuid($id) ? Equipment::query()->whereKey($id)->first() : null) ?? throw ErrorCode::EquipmentNotFound->problem();
    }

    /**
     * Noms de biens et de lots, dernière intervention terminée et prochaine échéance de plan : un nombre constant de requêtes pour toute la page.
     *
     * @param  iterable<Equipment>  $equipements
     */
    public function lookups(iterable $equipements, bool $withInterventions = false): EquipmentLookups
    {
        $ids = [];
        $biens = [];
        $lots = [];

        foreach ($equipements as $equipement) {
            $ids[] = $equipement->id;
            $biens[$equipement->property_id] = true;

            if ($equipement->unit_id !== null) {
                $lots[$equipement->unit_id] = true;
            }
        }

        return new EquipmentLookups(
            $biens === [] ? [] : $this->lots->propertyNames(array_keys($biens)),
            $lots === [] ? [] : $this->lots->findMany(array_keys($lots)),
            $ids === [] ? [] : $this->lastMaintenance($ids),
            $ids === [] ? [] : $this->nextMaintenance($ids),
            $withInterventions ? $this->recent($ids) : [],
        );
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, string>
     */
    private function lastMaintenance(array $ids): array
    {
        return $this->dates(Intervention::query()->whereIn('equipment_id', $ids)
            ->whereIn('status', [InterventionStatus::Completed->value, InterventionStatus::Invoiced->value, InterventionStatus::Closed->value])
            ->whereNotNull('completed_on')
            ->toBase()->selectRaw('equipment_id, MAX(completed_on) AS jour')->groupBy('equipment_id')->pluck('jour', 'equipment_id')->all());
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, string>
     */
    private function nextMaintenance(array $ids): array
    {
        return $this->dates(MaintenancePlan::query()->whereIn('equipment_id', $ids)->where('is_active', true)
            ->toBase()->selectRaw('equipment_id, MIN(next_due_on) AS jour')->groupBy('equipment_id')->pluck('jour', 'equipment_id')->all());
    }

    /**
     * @param  array<array-key, mixed>  $brutes
     * @return array<string, string>
     */
    private function dates(array $brutes): array
    {
        $dates = [];

        foreach ($brutes as $equipement => $jour) {
            $dates[(string) $equipement] = substr((string) $jour, 0, 10);
        }

        return $dates;
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, list<array{id: string, reference: string, title: string, status: string, due_on: string|null, reported_on: string}>>
     */
    private function recent(array $ids): array
    {
        $parEquipement = [];

        foreach ($ids as $id) {
            $parEquipement[$id] = array_values(Intervention::query()->where('equipment_id', $id)->orderByDesc('id')->limit(self::INTERVENTIONS_RECENTES)
                ->get()->map(fn (Intervention $i): array => [
                    'id' => $i->id,
                    'reference' => $i->reference,
                    'title' => $i->title,
                    'status' => $i->status->value,
                    'due_on' => $i->due_on?->toDateString(),
                    'reported_on' => $i->reported_on->toDateString(),
                ])->all());
        }

        return $parEquipement;
    }
}
