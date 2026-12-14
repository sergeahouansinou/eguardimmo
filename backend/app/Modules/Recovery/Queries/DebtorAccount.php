<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Queries;

use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Identity\Models\User;
use App\Modules\Leases\Data\LeaseData;
use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Leases\PublicApi\LeaseInsurances;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Parties\PublicApi\PartyLinks;
use App\Modules\Recovery\Data\DebtLineData;
use App\Modules\Recovery\Data\DebtorAccountData;
use App\Modules\Recovery\Data\DebtorLeaseData;
use App\Modules\Recovery\Data\DebtRowData;
use App\Modules\Recovery\Data\Receivable;
use App\Modules\Recovery\Data\TimelineEntryData;
use App\Modules\Recovery\Enums\ErrorCode;
use App\Modules\Recovery\Enums\ItemType;
use App\Modules\Recovery\Models\RecoveryAct;
use App\Modules\Recovery\Models\RecoveryCase;
use App\Modules\Recovery\Models\RecoveryReminder;
use App\Modules\Recovery\Support\Currencies;
use App\Modules\Rent\PublicApi\RentLedger;
use Carbon\CarbonImmutable;
use Money\Money;

/**
 * Compte et dette d'un locataire, bail par bail. Les requêtes croissent avec le nombre de baux de la personne, pas avec
 * celui de l'organisation.
 */
final readonly class DebtorAccount
{
    public function __construct(
        private PartyDirectory $parties,
        private PartyLinks $comptes,
        private LeaseParticipants $participants,
        private LeaseDirectory $baux,
        private LeaseInsurances $assurances,
        private DebtBook $livre,
        private DebtRows $rangees,
        private RentLedger $loyers,
        private LedgerReader $grandLivre,
        private OrganizationDirectory $organisations,
    ) {}

    public function of(string $partyId, ?string $leaseId, CarbonImmutable $today, bool $seesGuarantees): DebtorAccountData
    {
        $partie = $this->parties->find($partyId);
        $lignes = $this->participants->tenanciesOf($partyId);
        $ids = array_values(array_unique(array_map(fn ($l): string => $l->leaseId, $lignes)));
        $baux = [];

        foreach ($ids === [] ? [] : $this->baux->findMany($ids) as $bail) {
            if ($bail->status !== LeaseStatus::Draft && $bail->status !== LeaseStatus::Cancelled) {
                $baux[$bail->id] = $bail;
            }
        }

        if ($leaseId !== null) {
            $baux = array_intersect_key($baux, [$leaseId => true]);

            if ($baux === []) {
                throw ErrorCode::LeaseNotOfDebtor->problem();
            }
        }

        $devise = $this->organisations->currency();
        $zero = new Money(0, $devise);
        $dettes = [];

        foreach (array_keys($baux) as $id) {
            $due = array_values(array_filter($this->livre->read($today, leaseId: $id)->lines, fn (DebtLineData $l): bool => $l->partyId === $partyId))[0] ?? null;
            $dettes[] = $due ?? new DebtLineData($partyId, $id, [], $zero, $zero, null);
        }

        $decrites = $this->rangees->of($dettes, $today);
        $positions = $this->loyers->payerStandings(array_keys($baux), $today);
        $dues = array_merge([], ...array_map(fn (DebtLineData $l): array => $l->receivables, $dettes));
        $parts = $this->loyers->componentsOf(array_values(array_map(fn (Receivable $c): string => $c->id, array_filter($dues, fn (Receivable $c): bool => $c->type === ItemType::Installment))));
        $chronologies = $this->chronologies($decrites, $partyId);
        $solde = $zero;
        $resultat = [];

        foreach ($decrites as $rangee) {
            $bail = $baux[$rangee->line->leaseId];
            $solde = $solde->add($rangee->line->outstanding);
            $resultat[] = new DebtorLeaseData(
                row: $rangee,
                standing: $positions[$bail->id],
                components: array_intersect_key($parts, array_flip(array_map(fn (Receivable $c): string => $c->id, $rangee->line->receivables))),
                depositHeld: $this->grandLivre->depositBalance($bail->id, Currencies::of($bail->currency)),
                guarantors: $seesGuarantees ? $this->garants($bail, $partyId, $today) : null,
                insuredUntil: $this->assurances->coveredUntil($bail->id, $today),
                timeline: $chronologies[$bail->id] ?? [],
            );
        }

        $entrees = array_values(array_map(fn ($l): string => $l->validFrom, array_filter($lignes, fn ($l): bool => isset($baux[$l->leaseId]))));

        return new DebtorAccountData(
            $partyId,
            $partie->displayName,
            isset($this->comptes->accountsOf([$partyId])[$partyId]),
            $entrees === [] ? null : min($entrees),
            $solde,
            $resultat,
        );
    }

    /**
     * @return list<array{party_id: string, name: string|null, ends_on: string|null}>
     */
    private function garants(LeaseData $bail, string $partyId, CarbonImmutable $today): array
    {
        $garants = array_values(array_filter($this->participants->partiesOf($bail->id), fn ($l): bool => $l->role === LeasePartyRole::Guarantor
            && ($l->validTo === null || $l->validTo > $today->toDateString())
            && ($l->guaranteesPartyId === null || $l->guaranteesPartyId === $partyId)));
        $noms = $garants === [] ? [] : $this->parties->findMany(array_values(array_unique(array_map(fn ($l): string => $l->partyId, $garants))));

        return array_map(fn ($l): array => ['party_id' => $l->partyId, 'name' => ($noms[$l->partyId] ?? null)?->displayName, 'ends_on' => $l->guaranteeEndsOn], $garants);
    }

    /**
     * Échéances encore dues, actes des dossiers du locataire et relances hors dossier, du plus ancien au plus récent.
     *
     * @param  list<DebtRowData>  $rows
     * @return array<string, list<TimelineEntryData>> par bail
     */
    private function chronologies(array $rows, string $partyId): array
    {
        if ($rows === []) {
            return [];
        }

        $ids = array_map(fn (DebtRowData $r): string => $r->line->leaseId, $rows);
        $dossiers = RecoveryCase::query()->whereIn('lease_id', $ids)->where('debtor_party_id', $partyId)->get()->keyBy('id');
        $actes = $dossiers->isEmpty() ? collect() : RecoveryAct::query()->whereIn('case_id', $dossiers->modelKeys())->orderBy('performed_on')->orderBy('id')->get();
        $auteurs = $actes->isEmpty() ? collect() : User::withTrashed()->whereIn('id', $actes->pluck('author_user_id')->filter()->unique()->values()->all())->pluck('name', 'id');
        $entrees = [];

        foreach ($rows as $rangee) {
            foreach ($rangee->line->receivables as $creance) {
                $entrees[$rangee->line->leaseId][] = new TimelineEntryData('due', $creance->dueDate, $creance->type->value, amount: $creance->outstanding, reference: $creance->reference);
            }
        }

        $bailDuDossier = $dossiers->pluck('lease_id', 'id');

        foreach ($actes as $acte) {
            $auteur = $acte->author_user_id === null ? null : $auteurs->get($acte->author_user_id);
            $entrees[(string) $bailDuDossier->get($acte->case_id)][] = new TimelineEntryData('act', $acte->performed_on->toDateString(), $acte->type->value, note: $acte->note, reference: $acte->reference, author: is_string($auteur) ? $auteur : null);
        }

        foreach (RecoveryReminder::query()->whereIn('lease_id', $ids)->where('party_id', $partyId)->whereNull('act_id')->get() as $relance) {
            $entrees[$relance->lease_id][] = new TimelineEntryData('reminder', $relance->reminded_on->toDateString(), 'reminder');
        }

        foreach ($entrees as &$liste) {
            usort($liste, fn (TimelineEntryData $a, TimelineEntryData $b): int => strcmp($a->date, $b->date));
        }

        return $entrees;
    }
}
