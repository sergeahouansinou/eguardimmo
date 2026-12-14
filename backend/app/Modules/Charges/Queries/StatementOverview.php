<?php

declare(strict_types=1);

namespace App\Modules\Charges\Queries;

use App\Modules\Charges\Enums\ExerciseStatus;
use App\Modules\Charges\Enums\StatementSettlement;
use App\Modules\Charges\Enums\StatementStatus;
use App\Modules\Charges\Models\ChargeExercise;
use App\Modules\Charges\Models\ChargeStatement;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Rent\PublicApi\RentAdjustments;
use App\Shared\Http\ListWindow;
use Carbon\CarbonImmutable;

/**
 * Décomptes de régularisation d'un exercice (année de début de période), un par bail : KPI, onglets et filtres.
 */
final readonly class StatementOverview
{
    public function __construct(
        private LeaseDirectory $baux,
        private LeaseParticipants $participants,
        private UnitDirectory $lots,
        private PartyDirectory $parties,
        private RentAdjustments $compte,
        private OrganizationDirectory $organisation,
    ) {}

    /**
     * @param  array{year: int|null, tab: string, q: string|null, in: string, property: string|null, mandant: string|null, sort: string, direction: string|null, page: int, per_page: int}  $f
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>}
     */
    public function of(array $f, CarbonImmutable $today): array
    {
        $devise = $this->organisation->currency()->getCode();
        $exercices = ChargeExercise::query()->where('status', '!=', ExerciseStatus::Discarded->value)->get()->keyBy('id');
        $annees = array_values(array_unique(array_map(fn (ChargeExercise $e): int => $e->period_start->year, array_values($exercices->all()))));
        rsort($annees);
        $annee = $f['year'] ?? $annees[0] ?? $today->year - 1;
        $lignes = $this->rows(array_values($exercices->filter(fn (ChargeExercise $e): bool => $e->period_start->year === $annee)->all()), $devise);
        $m = fn (int $montant): array => ['amount' => $montant, 'currency' => $devise];
        $onglets = ['all' => $lignes];

        foreach (['draft', 'sent', 'settled'] as $etat) {
            $onglets[$etat] = array_values(array_filter($lignes, fn (array $l): bool => $l['state'] === $etat));
        }

        $retenues = array_values(array_filter($onglets[$f['tab']], fn (array $l): bool => $this->keeps($l, $f)));
        $cle = match ($f['sort']) {
            'tenant' => 'tenant_name',
            'balance', 'provisions', 'actual' => $f['sort'],
            default => 'unit_reference',
        };
        $descendant = $f['direction'] === 'desc';
        usort($retenues, fn (array $a, array $b): int => ListWindow::compare($a[$cle], $b[$cle], $descendant) ?: strcmp($a['id'], $b['id']));
        $fenetre = ListWindow::page($retenues, $f['page'], $f['per_page'], $today->toDateString());
        $reclamer = array_values(array_filter($lignes, fn (array $l): bool => $l['balance'] > 0));
        $rembourser = array_values(array_filter($lignes, fn (array $l): bool => $l['balance'] < 0));
        $biens = [];
        $mandants = [];

        foreach ($lignes as $l) {
            $biens[$l['property_id']] = (string) $l['property_name'];
            $l['mandant_id'] === null ?: $mandants[$l['mandant_id']] = (string) $l['mandant_name'];
        }

        return [
            'data' => array_map(fn (array $l): array => [
                'id' => $l['id'],
                'exercise_id' => $l['exercise_id'],
                'number' => $l['number'],
                'lease' => ['id' => $l['lease_id'], 'reference' => $l['lease_reference']],
                'tenant' => $l['tenant_id'] === null ? null : ['id' => $l['tenant_id'], 'name' => $l['tenant_name']],
                'unit' => $l['unit_id'] === null ? null : ['id' => $l['unit_id'], 'reference' => $l['unit_reference']],
                'property' => ['id' => $l['property_id'], 'name' => $l['property_name']],
                'mandant' => $l['mandant_id'] === null ? null : ['id' => $l['mandant_id'], 'name' => $l['mandant_name']],
                'period' => ['start' => $l['start'], 'end' => $l['end']],
                'provisions' => $m($l['provisions']),
                'actual' => $m($l['actual']),
                'balance' => $m($l['balance']),
                'state' => $l['state'],
                'status' => $l['status'],
                'settlement' => $l['settlement'],
                'lock_version' => $l['lock_version'],
            ], $fenetre['rows']),
            'meta' => [
                ...$fenetre['meta'],
                'year' => $annee,
                'years' => $annees,
                'tabs' => array_map(count(...), $onglets),
                'kpis' => [
                    'statements' => ['count' => count($lignes), 'sent' => count($onglets['sent']), 'settled' => count($onglets['settled'])],
                    'to_claim' => ['amount' => $m((int) array_sum(array_column($reclamer, 'balance'))), 'count' => count($reclamer)],
                    'to_refund' => ['amount' => $m(-(int) array_sum(array_column($rembourser, 'balance'))), 'count' => count($rembourser)],
                    'drafts' => ['count' => count($onglets['draft']), 'units' => array_values(array_unique(array_filter(array_column($onglets['draft'], 'unit_reference'))))],
                ],
                'choices' => ['properties' => ListWindow::options($biens), 'mandants' => ListWindow::options($mandants)],
            ],
        ];
    }

    /**
     * @param  list<ChargeExercise>  $exercices
     * @return list<array{id: string, exercise_id: string, number: string|null, lease_id: string, lease_reference: string|null, tenant_id: string|null, tenant_name: string|null, unit_id: string|null, unit_reference: string|null, property_id: string, property_name: string|null, mandant_id: string|null, mandant_name: string|null, start: string, end: string, provisions: int, actual: int, balance: int, state: string, status: string, settlement: string|null, lock_version: int}>
     */
    private function rows(array $exercices, string $devise): array
    {
        if ($exercices === []) {
            return [];
        }

        $parId = [];

        foreach ($exercices as $exercice) {
            $parId[$exercice->id] = $exercice;
        }

        $decomptes = array_values(ChargeStatement::query()->whereIn('exercise_id', array_keys($parId))->where('currency', $devise)
            ->where('status', '!=', StatementStatus::Superseded->value)->get()->all());

        if ($decomptes === []) {
            return [];
        }

        $bauxIds = array_values(array_unique(array_map(fn (ChargeStatement $d): string => $d->lease_id, $decomptes)));
        $baux = [];

        foreach ($this->baux->findMany($bauxIds) as $bail) {
            $baux[$bail->id] = $bail;
        }

        $parFin = [];

        foreach ($decomptes as $d) {
            $parFin[$parId[$d->exercise_id]->period_end->toDateString()][] = $d->lease_id;
        }

        $locataires = [];

        foreach ($parFin as $fin => $ids) {
            foreach ($this->participants->tenantsAtMany(array_values(array_unique($ids)), CarbonImmutable::parse($fin)->subDay()) as $bailId => $parties) {
                $locataires[$fin][$bailId] = $parties[0]->partyId ?? null;
            }
        }

        $lots = $this->lots->findMany(array_values(array_unique(array_filter(array_map(fn ($b): ?string => $b->units[0]->unitId ?? null, array_values($baux))))));
        $biens = $this->lots->propertyNames(array_values(array_unique(array_map(fn (ChargeExercise $e): string => $e->property_id, $exercices))));
        $ids = array_map(fn (ChargeStatement $d): ?string => $d->mandant_party_id, $decomptes);

        foreach ($locataires as $parBail) {
            array_push($ids, ...array_values($parBail));
        }

        $personnes = $this->parties->findMany(array_values(array_unique(array_filter($ids))));
        $soldes = array_flip($this->compte->settledStatements(array_values(array_map(fn (ChargeStatement $d): string => $d->id,
            array_filter($decomptes, fn (ChargeStatement $d): bool => $d->status === StatementStatus::Issued)))));
        $lignes = [];

        foreach ($decomptes as $d) {
            $exercice = $parId[$d->exercise_id];
            $locataire = $locataires[$exercice->period_end->toDateString()][$d->lease_id] ?? null;
            $lotId = isset($baux[$d->lease_id]) ? ($baux[$d->lease_id]->units[0]->unitId ?? null) : null;
            $lignes[] = [
                'id' => $d->id,
                'exercise_id' => $d->exercise_id,
                'number' => $d->number,
                'lease_id' => $d->lease_id,
                'lease_reference' => ($baux[$d->lease_id] ?? null)?->reference,
                'tenant_id' => $locataire,
                'tenant_name' => $locataire === null ? null : ($personnes[$locataire] ?? null)?->displayName,
                'unit_id' => $lotId,
                'unit_reference' => $lotId === null ? null : ($lots[$lotId] ?? null)?->reference,
                'property_id' => $exercice->property_id,
                'property_name' => $biens[$exercice->property_id] ?? null,
                'mandant_id' => $d->mandant_party_id,
                'mandant_name' => $d->mandant_party_id === null ? null : ($personnes[$d->mandant_party_id] ?? null)?->displayName,
                'start' => $exercice->period_start->toDateString(),
                'end' => $exercice->period_end->toDateString(),
                'provisions' => (int) $d->provisions_called->getAmount(),
                'actual' => (int) $d->share_total->getAmount(),
                'balance' => (int) $d->balance->getAmount(),
                'state' => match (true) {
                    $d->status !== StatementStatus::Issued => 'draft',
                    $d->settlement === StatementSettlement::None, isset($soldes[$d->id]) => 'settled',
                    default => 'sent',
                },
                'status' => $d->status->value,
                'settlement' => $d->settlement?->value,
                'lock_version' => $d->lock_version,
            ];
        }

        return $lignes;
    }

    /**
     * @param  array<string, mixed>  $l
     * @param  array<string, mixed>  $f
     */
    private function keeps(array $l, array $f): bool
    {
        $textes = match ($f['in']) {
            'tenant' => [$l['tenant_name']],
            'unit' => [$l['unit_reference']],
            'property' => [$l['property_name']],
            default => [$l['tenant_name'], $l['unit_reference'], $l['property_name'], $l['number']],
        };

        return ListWindow::found($textes, $f['q'])
            && ($f['property'] === null || $l['property_id'] === $f['property'])
            && ($f['mandant'] === null || $l['mandant_id'] === $f['mandant']);
    }
}
