<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Queries;

use App\Modules\Incidents\Data\IncidentDetailData;
use App\Modules\Incidents\Data\IncidentFilters;
use App\Modules\Incidents\Data\IncidentPageData;
use App\Modules\Incidents\Data\IncidentViewData;
use App\Modules\Incidents\Enums\ErrorCode;
use App\Modules\Incidents\Enums\IncidentStatus;
use App\Modules\Incidents\Models\Incident;
use App\Modules\Incidents\Support\IncidentTaskViews;
use App\Modules\Incidents\Support\IncidentViews;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Database\LikePattern;
use App\Shared\Http\ListWindow;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Str;

final readonly class Incidents
{
    public function __construct(
        private IncidentViews $vues,
        private IncidentTaskViews $taches,
        private UnitDirectory $lots,
    ) {}

    public function get(string $id): Incident
    {
        return (Str::isUuid($id) ? Incident::query()->find($id) : null) ?? throw ErrorCode::IncidentNotFound->problem();
    }

    public function view(Incident $incident): IncidentViewData
    {
        return $this->vues->of([$incident])[0];
    }

    public function detail(Incident $incident): IncidentDetailData
    {
        $lot = $this->lots->find($incident->unit_id);

        return new IncidentDetailData($this->view($incident), [
            'line1' => $lot->address['line1'],
            'line2' => $lot->address['line2'] ?? null,
            'postal_code' => $lot->address['postal_code'],
            'city' => $lot->address['city'],
            'country' => $lot->address['country'],
        ], $this->taches->of($incident->id));
    }

    /**
     * Les compteurs suivent la priorité, le lot et la recherche, jamais le statut : ils servent de filtres à l'écran.
     */
    public function page(IncidentFilters $filtres): IncidentPageData
    {
        $base = $this->filtered($filtres);
        $page = (clone $base)
            ->when($filtres->status !== null, fn (Builder $q) => $q->where('status', $filtres->status?->value))
            ->orderByDesc('id')
            ->cursorPaginate($filtres->perPage);
        /** @var list<Incident> $incidents */
        $incidents = array_values($page->items());

        return new IncidentPageData($this->vues->of($incidents), $page->hasMorePages(), $page->nextCursor()?->encode(), $this->counts($base));
    }

    /**
     * @return Builder<Incident>
     */
    private function filtered(IncidentFilters $filtres): Builder
    {
        return Incident::query()
            ->when($filtres->priority !== null, fn (Builder $q) => $q->where('priority', $filtres->priority?->value))
            ->when($filtres->unitId !== null, fn (Builder $q) => $q->where('unit_id', $filtres->unitId))
            ->when($filtres->search !== null, fn (Builder $q) => $this->searching($q, (string) $filtres->search));
    }

    /**
     * @param  Builder<Incident>  $requete
     */
    private function searching(Builder $requete, string $terme): void
    {
        $motif = LikePattern::contains($terme);
        $lots = $this->unitsNamed($terme);

        $requete->where(function (Builder $q) use ($motif, $lots): void {
            $q->whereRaw("LOWER(description) LIKE ? ESCAPE '!'", [$motif])
                ->orWhereRaw("LOWER(zone) LIKE ? ESCAPE '!'", [$motif])
                ->orWhereRaw("LOWER(element) LIKE ? ESCAPE '!'", [$motif])
                ->orWhereIn('unit_id', $lots);
        });
    }

    /**
     * La référence d'un lot appartient à Properties : elle se compare en PHP, sur les seuls lots qui portent un incident.
     *
     * @return list<string>
     */
    private function unitsNamed(string $terme): array
    {
        /** @var list<string> $ids */
        $ids = Incident::query()->toBase()->distinct()->pluck('unit_id')->all();

        if ($ids === []) {
            return [];
        }

        $trouves = [];

        foreach ($this->lots->findMany($ids) as $id => $lot) {
            if (ListWindow::found([$lot->reference], $terme)) {
                $trouves[] = $id;
            }
        }

        return $trouves;
    }

    /**
     * @param  Builder<Incident>  $base
     * @return array{pending: int, in_progress: int, resolved: int, ignored: int, cancelled: int, total: int}
     */
    private function counts(Builder $base): array
    {
        $parStatut = (clone $base)->toBase()->selectRaw('status, COUNT(*) AS total')->groupBy('status')->pluck('total', 'status');
        $compte = fn (IncidentStatus $s): int => (int) ($parStatut[$s->value] ?? 0);

        return [
            'pending' => $compte(IncidentStatus::Pending),
            'in_progress' => $compte(IncidentStatus::InProgress),
            'resolved' => $compte(IncidentStatus::Resolved),
            'ignored' => $compte(IncidentStatus::Ignored),
            'cancelled' => $compte(IncidentStatus::Cancelled),
            'total' => (int) $parStatut->sum(),
        ];
    }
}
