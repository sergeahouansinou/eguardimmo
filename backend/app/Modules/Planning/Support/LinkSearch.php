<?php

declare(strict_types=1);

namespace App\Modules\Planning\Support;

use App\Modules\Planning\Models\PlanningEvent;
use App\Modules\Planning\Models\PlanningTask;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;

/**
 * Recherche par bien ou par locataire : les libellés appartiennent à d'autres modules, ils se comparent en PHP sur les seuls
 * liens réellement portés par les tâches ou les événements.
 */
final readonly class LinkSearch
{
    public function __construct(private LinkLabels $libelles) {}

    /**
     * @param  Builder<PlanningTask>|Builder<PlanningEvent>  $requete
     * @return array{units: list<string>, properties: list<string>}
     */
    public function properties(Builder $requete, string $terme): array
    {
        $liens = $requete->toBase()->select(['unit_id', 'property_id'])->distinct()->get();
        $libelles = $this->libelles->of(
            array_values($liens->pluck('unit_id')->all()),
            array_values($liens->pluck('property_id')->all()),
            [],
            CarbonImmutable::now(),
        );
        $lots = [];

        foreach ($libelles->units as $id => $lot) {
            if (ListWindow::found([$lot->reference, $lot->address['line1'], $lot->address['city']], $terme)) {
                $lots[] = $id;
            }
        }

        return ['units' => $lots, 'properties' => array_keys(array_filter($libelles->properties, fn (string $nom): bool => ListWindow::found([$nom], $terme)))];
    }

    /**
     * Baux dont un locataire en place à cette date porte ce nom.
     *
     * @param  Builder<PlanningTask>|Builder<PlanningEvent>  $requete
     * @return list<string>
     */
    public function leasesOfTenants(Builder $requete, string $terme, CarbonImmutable $date): array
    {
        $baux = array_values($requete->toBase()->whereNotNull('lease_id')->distinct()->pluck('lease_id')->all());
        $locataires = $this->libelles->of([], [], $baux, $date)->tenants;

        return array_keys(array_filter($locataires, fn (array $duBail): bool => ListWindow::found(array_column($duBail, 'name'), $terme)));
    }
}
