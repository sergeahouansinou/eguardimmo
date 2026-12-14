<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Funds;

use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\MandateFeePeriodData;
use App\Modules\OwnerFunds\PublicApi\OwnerFeeDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Reporting\Enums\ReportStatus;
use App\Modules\Reporting\Models\ManagementReport;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\FactsReader;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Collection;
use Money\Currency;

/**
 * Comptes rendus d'une période, un mandant couvert par ligne, qu'un compte rendu existe ou non.
 */
final readonly class ReportsBoard
{
    private const int HISTORY_MONTHS = 18;

    public function __construct(
        private MandateDirectory $mandats,
        private PartyDirectory $parties,
        private OwnerFeeDirectory $honoraires,
        private LeaseDirectory $baux,
        private FactsReader $faits,
        private FundsMandants $mandants,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(CarbonImmutable $from, CarbonImmutable $to, CarbonImmutable $today): array
    {
        $devise = $this->organisations->currency();
        $lots = [];
        $references = [];

        foreach ($this->mandats->coverageDuring($from, $to) as $s) {
            $lots[$s->mandantPartyId][$s->unitId] = $s->unitId;
            $references[$s->mandantPartyId][$s->mandateId] = ['id' => $s->mandateId, 'reference' => $s->reference];
        }

        $ids = array_keys($lots);
        $cartes = $ids === [] ? [] : $this->parties->contactCards($ids);
        $rapports = $this->reports($ids, $from, $to);
        $envois = $this->lastSent($ids, $today);
        $quittances = $this->receipts($lots, $from, $to);
        $chiffres = $this->figures($from, $to, $today);
        $lignes = [];

        foreach ($ids as $id) {
            $rapport = $rapports[$id] ?? null;
            $dernier = $envois[$id] ?? null;
            $fige = $rapport !== null && $rapport->status !== ReportStatus::Draft && $rapport->collected_total !== null;

            $lignes[] = [
                'mandant' => AgencyShape::mandant($cartes[$id]),
                'mandates' => array_values($references[$id]),
                'unit_count' => count($lots[$id]),
                'status' => $rapport === null ? 'to_generate' : $rapport->status->value,
                'report' => $rapport === null ? null : [
                    'id' => $rapport->id,
                    'number' => $rapport->number,
                    'lock_version' => $rapport->lock_version,
                    'scheduled_for' => $rapport->scheduled_for?->toIso8601String(),
                    'published_at' => $rapport->published_at?->toIso8601String(),
                    'first_read_at' => $rapport->first_read_at?->toIso8601String(),
                ],
                ...($fige ? $this->frozen($rapport, $devise) : ($chiffres === null ? ['source' => null, 'collected' => null, 'fees' => null, 'net' => null] : $this->estimated($chiffres[$id] ?? [], $devise))),
                'receipts_count' => $quittances[$id] ?? 0,
                'last_sent' => $dernier === null ? null : [
                    'published_at' => $dernier->published_at?->toIso8601String(),
                    'period_start' => $dernier->period_start->toDateString(),
                    'period_end' => $dernier->period()->to->toDateString(),
                ],
            ];
        }

        usort($lignes, fn (array $a, array $b): int => strnatcasecmp($a['mandant']['display_name'], $b['mandant']['display_name']));
        $par = fn (string $etat): int => count(array_filter($lignes, fn (array $l): bool => $l['status'] === $etat));
        $total = fn (string $cle): ?array => in_array(null, array_column($lignes, $cle), true) ? null : Amount::minor(array_sum(array_map(fn (array $l): int => $l[$cle]['amount'], $lignes)), $devise);

        return [
            'period' => ['from' => $from->toDateString(), 'to' => $to->toDateString()],
            'currency' => $devise->getCode(),
            'rows' => $lignes,
            'totals' => [
                'unit_count' => array_sum(array_column($lignes, 'unit_count')),
                'receipts_count' => array_sum(array_column($lignes, 'receipts_count')),
                'collected' => $total('collected'),
                'fees' => $total('fees'),
                'net' => $total('net'),
            ],
            'counts' => [
                'to_generate' => $par('to_generate'),
                'draft' => $par('draft'),
                'generated' => $par('generated'),
                'published' => $par('published'),
                'sent_total' => ManagementReport::query()->where('status', ReportStatus::Published->value)->count(),
            ],
            'kpis' => ['last_send' => $this->lastSend(), 'next_send' => $this->nextSend($today)],
        ];
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, ManagementReport> le plus récent compte rendu vivant de la période, par mandant
     */
    private function reports(array $ids, CarbonImmutable $from, CarbonImmutable $to): array
    {
        return $this->latestByMandant(ManagementReport::query()
            ->whereIn('mandant_party_id', $ids)
            ->whereIn('status', [ReportStatus::Draft->value, ReportStatus::Generated->value, ReportStatus::Published->value])
            ->where('period_start', '<=', $to->toDateString())->where('period_end', '>', $from->toDateString())
            ->orderByDesc('id')->get());
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, ManagementReport>
     */
    private function lastSent(array $ids, CarbonImmutable $today): array
    {
        return $this->latestByMandant(ManagementReport::query()
            ->whereIn('mandant_party_id', $ids)->where('status', ReportStatus::Published->value)
            ->where('published_at', '>=', $today->subMonths(self::HISTORY_MONTHS))
            ->orderByDesc('published_at')->orderByDesc('id')
            ->get(['id', 'organization_id', 'mandant_party_id', 'period_kind', 'period_start', 'period_end', 'published_at']));
    }

    /**
     * @param  Collection<int, ManagementReport>  $rapports
     * @return array<string, ManagementReport>
     */
    private function latestByMandant(Collection $rapports): array
    {
        $parMandant = [];

        foreach ($rapports as $r) {
            $parMandant[$r->mandant_party_id] ??= $r;
        }

        return $parMandant;
    }

    /**
     * @param  array<string, array<string, string>>  $lots
     * @return array<string, int>
     */
    private function receipts(array $lots, CarbonImmutable $from, CarbonImmutable $to): array
    {
        $unites = [];

        foreach ($lots as $mandant => $parLot) {
            foreach ($parLot as $lot) {
                $unites[$lot] = $mandant;
            }
        }

        if ($unites === []) {
            return [];
        }

        $mandantDuBail = [];

        foreach ($this->baux->occupiedBetween(array_keys($unites), $from, $to->addDay()) as $o) {
            $mandantDuBail[$o->leaseId] = $unites[$o->unitId];
        }

        $comptes = [];

        foreach ($this->faits->receiptCounts(array_keys($mandantDuBail), $from, $to) as $bail => $nombre) {
            $comptes[$mandantDuBail[$bail]] = ($comptes[$mandantDuBail[$bail]] ?? 0) + $nombre;
        }

        return $comptes;
    }

    /**
     * Encaissé et honoraires du grand livre, seulement sur des mois entiers.
     *
     * @return array<string, list<MandateFeePeriodData>>|null
     */
    private function figures(CarbonImmutable $from, CarbonImmutable $to, CarbonImmutable $today): ?array
    {
        if ($from->day !== 1 || $to->day !== $to->daysInMonth || ! $this->honoraires->isActive()) {
            return null;
        }

        $parMandant = [];

        foreach ($this->honoraires->between($from, $to, $today) as $m) {
            $parMandant[$m->mandantPartyId][] = $m;
        }

        return $parMandant;
    }

    /**
     * @param  list<MandateFeePeriodData>  $mandats
     * @return array<string, mixed>
     */
    private function estimated(array $mandats, Currency $devise): array
    {
        $encaisse = array_sum(array_map(fn (MandateFeePeriodData $m): int => $m->collected, $mandats));
        $honoraires = 0;

        foreach ($mandats as $m) {
            if ($m->net === null) {
                return ['source' => 'ledger', 'collected' => Amount::minor($encaisse, $devise), 'fees' => null, 'net' => null];
            }

            $honoraires += $m->net + $m->tax;
        }

        return ['source' => 'ledger', 'collected' => Amount::minor($encaisse, $devise), 'fees' => Amount::minor($honoraires, $devise), 'net' => Amount::minor($encaisse - $honoraires, $devise)];
    }

    /**
     * @return array<string, mixed>
     */
    private function frozen(ManagementReport $r, Currency $devise): array
    {
        $encaisse = (int) $r->collected_total;

        return [
            'source' => 'report',
            'collected' => Amount::minor($encaisse, $devise),
            'fees' => Amount::minor((int) $r->fees_total, $devise),
            'net' => Amount::minor($encaisse - (int) $r->fees_total - (int) $r->works_total + (int) $r->adjustments_total, $devise),
        ];
    }

    /**
     * @return array{date: string, reports: int, read: int, period_start: string, period_end: string}|null
     */
    private function lastSend(): ?array
    {
        $dernier = ManagementReport::query()->where('status', ReportStatus::Published->value)->orderByDesc('published_at')->orderByDesc('id')->first();

        if ($dernier === null || $dernier->published_at === null) {
            return null;
        }

        $jour = CarbonImmutable::instance($dernier->published_at)->startOfDay();
        $duJour = ManagementReport::query()->where('status', ReportStatus::Published->value)
            ->where('published_at', '>=', $jour)->where('published_at', '<', $jour->addDay());

        return [
            'date' => $jour->toDateString(),
            'reports' => (clone $duJour)->count(),
            'read' => $duJour->whereNotNull('first_read_at')->count(),
            'period_start' => $dernier->period_start->toDateString(),
            'period_end' => $dernier->period()->to->toDateString(),
        ];
    }

    /**
     * La première publication planifiée ; à défaut le prochain jour de reversement.
     *
     * @return array{date: string, source: 'scheduled'|'payout_day'}|null
     */
    private function nextSend(CarbonImmutable $today): ?array
    {
        $planifie = ManagementReport::query()->where('status', ReportStatus::Generated->value)->whereNotNull('scheduled_for')->orderBy('scheduled_for')->first();

        if ($planifie?->scheduled_for !== null) {
            return ['date' => $planifie->scheduled_for->toDateString(), 'source' => 'scheduled'];
        }

        $dates = array_filter(array_map(fn ($m): ?string => $m->scheduledOn, array_values($this->mandants->all($today))));

        return $dates === [] ? null : ['date' => min($dates), 'source' => 'payout_day'];
    }
}
