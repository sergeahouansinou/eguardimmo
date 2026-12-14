<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Support;

use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Database\LikePattern;
use App\Shared\Http\ListWindow;
use Illuminate\Database\Eloquent\Builder;

/**
 * Recherche d'interventions. Les noms de biens et d'intervenants appartiennent à d'autres modules : ils se comparent en PHP sur
 * les seuls biens et intervenants réellement cités par des interventions.
 */
final readonly class InterventionSearch
{
    public function __construct(
        private UnitDirectory $lots,
        private PartyDirectory $parties,
    ) {}

    /**
     * @param  Builder<Intervention>  $requete
     * @param  ?string  $dans  null ou `subject` : référence et sujet
     */
    public function apply(Builder $requete, string $terme, ?string $dans): void
    {
        $sujet = in_array($dans, [null, 'all', 'subject'], true);
        $lots = $biens = $intervenants = [];

        if ($dans === 'all' || $dans === 'property') {
            [$lots, $biens] = $this->places($terme);
        }

        if ($dans === 'all' || $dans === 'supplier') {
            $intervenants = $this->suppliers($terme);
        }

        $requete->where(function (Builder $q) use ($terme, $sujet, $lots, $biens, $intervenants): void {
            $q->whereIn('unit_id', $lots)->orWhereIn('property_id', $biens)->orWhereIn('supplier_party_id', $intervenants);

            if ($sujet) {
                $motif = LikePattern::contains($terme);
                $q->orWhereRaw("LOWER(reference) LIKE ? ESCAPE '!'", [$motif])->orWhereRaw("LOWER(title) LIKE ? ESCAPE '!'", [$motif]);
            }
        });
    }

    /**
     * @return array{list<string>, list<string>} lots puis biens dont le nom correspond
     */
    private function places(string $terme): array
    {
        $liens = Intervention::query()->toBase()->select(['unit_id', 'property_id'])->distinct()->get();
        $idsLots = array_values(array_filter($liens->pluck('unit_id')->unique()->all()));
        $idsBiens = array_values(array_filter($liens->pluck('property_id')->unique()->all()));
        $lots = [];

        foreach ($idsLots === [] ? [] : $this->lots->findMany($idsLots) as $id => $lot) {
            if (ListWindow::found([$lot->reference, $lot->address['line1'], $lot->address['city']], $terme)) {
                $lots[] = $id;
            }
        }

        $biens = [];

        foreach ($idsBiens === [] ? [] : $this->lots->findProperties($idsBiens) as $id => $bien) {
            if (ListWindow::found([$bien->name], $terme)) {
                $biens[] = $id;
            }
        }

        return [$lots, $biens];
    }

    /**
     * @return list<string>
     */
    private function suppliers(string $terme): array
    {
        $ids = array_values(Intervention::query()->whereNotNull('supplier_party_id')->toBase()->distinct()->pluck('supplier_party_id')->all());
        $fiches = $ids === [] ? [] : $this->parties->contactCards($ids);

        return array_keys(array_filter($fiches, fn ($fiche): bool => ListWindow::found([$fiche->displayName], $terme)));
    }
}
