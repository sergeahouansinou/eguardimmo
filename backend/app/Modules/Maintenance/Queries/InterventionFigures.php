<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Maintenance\Enums\InterventionTab;
use App\Modules\Maintenance\Enums\Priority;
use App\Modules\Maintenance\Enums\QuoteStatus;
use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Maintenance\Models\InterventionQuote;
use App\Modules\Properties\PublicApi\UnitDirectory;
use Carbon\CarbonImmutable;

/**
 * Indicateurs de la liste des interventions, sur toute l'organisation : ils ne suivent aucun filtre.
 */
final readonly class InterventionFigures
{
    public function __construct(private UnitDirectory $lots) {}

    /**
     * @return array<string, mixed>
     */
    public function of(CarbonImmutable $today): array
    {
        return [
            'open' => $this->open(),
            'quotes_to_submit' => $this->quotesToSubmit(),
            'completed_last_month' => $this->completedLastMonth($today),
        ];
    }

    /**
     * @return array{count: int, urgent: int}
     */
    private function open(): array
    {
        $ligne = Intervention::query()->whereIn('status', InterventionTab::Open->statuses())->toBase()
            ->selectRaw('COUNT(*) AS total, SUM(CASE WHEN priority = ? THEN 1 ELSE 0 END) AS urgentes', [Priority::Urgent->value])
            ->first();

        return ['count' => (int) ($ligne->total ?? 0), 'urgent' => (int) ($ligne->urgentes ?? 0)];
    }

    /**
     * Devis reçus, pas encore soumis, d'interventions ouvertes ; `first` est le plus ancien.
     *
     * @return array{count: int, first: array<string, mixed>|null}
     */
    private function quotesToSubmit(): array
    {
        $recus = InterventionQuote::query()
            ->where('status', QuoteStatus::Received)
            ->whereIn('intervention_id', Intervention::query()->select('id')->whereIn('status', InterventionTab::Open->statuses()));
        $total = (clone $recus)->count();
        $premier = $total === 0 ? null : $recus->orderBy('created_at')->orderBy('id')->first();

        if ($premier === null) {
            return ['count' => 0, 'first' => null];
        }

        $intervention = Intervention::query()->whereKey($premier->intervention_id)->firstOrFail();
        $lot = $intervention->unit_id === null ? null : $this->lots->find($intervention->unit_id);

        return ['count' => $total, 'first' => [
            'intervention_id' => $intervention->id,
            'title' => $intervention->title,
            'unit' => $lot === null ? null : ['id' => $lot->id, 'reference' => $lot->reference, 'property_name' => $lot->propertyName],
            'amount' => ['amount' => (int) $premier->total_gross->getAmount(), 'currency' => $premier->currency],
        ]];
    }

    /**
     * @return array{month: string, count: int, average_days: int|null}
     */
    private function completedLastMonth(CarbonImmutable $today): array
    {
        $fin = $today->startOfMonth();
        $debut = $fin->subMonth();
        $terminees = Intervention::query()
            ->whereIn('status', InterventionTab::Done->statuses())
            ->where('completed_on', '>=', $debut->toDateString())
            ->where('completed_on', '<', $fin->toDateString())
            ->get(['id', 'reported_on', 'completed_on']);
        $jours = $terminees->sum(fn (Intervention $i): int => (int) $i->reported_on->diffInDays($i->completed_on));

        return [
            'month' => $debut->format('Y-m'),
            'count' => $terminees->count(),
            'average_days' => $terminees->isEmpty() ? null : (int) round($jours / $terminees->count()),
        ];
    }
}
