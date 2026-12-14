<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Tenancy;

use App\Modules\Catalog\Enums\LeaseComponentSemantic;
use App\Modules\Catalog\Enums\UnitTypeSemantic;
use App\Modules\Leases\Data\LeaseData;
use App\Modules\Leases\Data\LeaseTermLineData;
use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\LeasePhase;
use App\Modules\Leases\Enums\LettingKind;
use App\Modules\Leases\Enums\NoticeGivenBy;
use App\Modules\Leases\Enums\NoticeRequestStatus;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Leases\PublicApi\LeaseSchedule;
use App\Modules\Leases\PublicApi\RegimeRules;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Parties\Data\PartyContactCardData;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\Data\UnitData;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Rent\Data\UnpaidInstallmentData;
use App\Modules\Rent\PublicApi\RentLedger;
use App\Modules\Reporting\Data\AgencyDebtData;
use App\Modules\Reporting\Data\LeaseCardData;
use App\Modules\Reporting\Data\NoticeRequestFactData;
use App\Modules\Reporting\Data\PortfolioRentData;
use App\Modules\Reporting\Data\TenancyLineData;
use App\Modules\Reporting\Support\LeaseClock;
use Carbon\CarbonImmutable;

/**
 * Compose les baux de l'organisation en lectures groupées : aucune requête par bail.
 */
final readonly class LeaseBook
{
    private const int PAGE_IMPAYES = 500;

    public function __construct(
        private TenancyFacts $faits,
        private LeaseDirectory $baux,
        private LeaseSchedule $echeancier,
        private RegimeRules $regimes,
        private UnitDirectory $lots,
        private MandateDirectory $mandats,
        private PartyDirectory $parties,
        private RentLedger $loyers,
    ) {}

    /**
     * @param  list<string>|null  $leaseIds  null : tous les baux non archivés et non annulés
     * @param  ?CarbonImmutable  $punctualSince  borne la ponctualité aux échéances depuis ce jour
     * @return array<string, LeaseCardData> par identifiant
     */
    public function of(CarbonImmutable $today, ?array $leaseIds = null, ?CarbonImmutable $punctualSince = null): array
    {
        $faits = $this->faits->leases($leaseIds);
        $ids = array_keys($faits);

        if ($ids === []) {
            return [];
        }

        $jour = $today->toDateString();
        $baux = $this->baux->findMany($ids);
        $lignes = $this->faits->lines($ids);
        $lots = $this->lots->findMany(array_values(array_unique(array_filter(array_map(fn (LeaseData $b): ?string => $b->units[0]->unitId ?? null, $baux)))));
        $couvertures = $this->mandats->coveringUnits(array_keys($lots), $today);
        $idsParties = array_values(array_map(fn ($c): string => $c->mandantPartyId, $couvertures));

        foreach ($lignes as $liste) {
            foreach ($liste as $ligne) {
                $idsParties[] = $ligne->partyId;
            }
        }

        $parties = $this->parties->contactCards(array_values(array_unique($idsParties)));
        [$premier, $dernier] = array_reduce($baux, fn (array $bornes, LeaseData $b): array => [min($bornes[0], $b->startsOn), max($bornes[1], $b->startsOn)], [$jour, $jour]);
        $termes = $this->echeancier->linesBetweenMany($ids, CarbonImmutable::parse($premier), CarbonImmutable::parse($dernier));
        $impayes = $this->unpaid($today);
        $positions = $this->loyers->payerStandings($ids, $today, $punctualSince);
        $assurances = $this->faits->insurances($ids);
        $revisions = $this->faits->lastRevisions($ids);
        $demandes = [];

        foreach ($this->faits->noticeRequests() as $demande) {
            if ($demande->status === NoticeRequestStatus::Closed) {
                $demandes[$demande->leaseId] = $demande;
            }
        }

        $cartes = [];

        foreach ($baux as $bail) {
            $fait = $faits[$bail->id];
            $reference = LeaseClock::referenceDay($bail, $jour);
            $phase = LeaseClock::phase($bail, $jour);
            $lot = isset($bail->units[0]) ? $lots[$bail->units[0]->unitId] : null;
            $couverture = $lot === null ? null : ($couvertures[$lot->id] ?? null);
            $siennes = $lignes[$bail->id] ?? [];
            $enVigueur = array_values(array_filter($termes[$bail->id] ?? [], fn (LeaseTermLineData $t): bool => $t->validFrom <= $reference && ($t->validTo === null || $t->validTo > $reference)));
            $donnees = $fait->jurisdictionData;
            $presents = fn (LeasePartyRole $role): array => $this->present($siennes, $role, $reference, $parties);
            [$assurance, $jusquau] = $this->insurance($phase, $lot, $assurances, $bail->id, $jour);
            $demande = $bail->noticeReceivedOn === null ? null : ($demandes[$bail->id] ?? null);

            $cartes[$bail->id] = new LeaseCardData(
                lease: $bail,
                phase: $phase,
                letting: LettingKind::fromRegime($bail->regimeKey),
                effectiveEnd: LeaseClock::effectiveEnd($bail),
                unit: $lot,
                lines: $siennes,
                tenants: $presents(LeasePartyRole::Tenant),
                guarantors: $presents(LeasePartyRole::Guarantor),
                mandate: $couverture,
                mandant: $couverture === null ? null : ($parties[$couverture->mandantPartyId] ?? null),
                rent: $this->rent($enVigueur),
                unpaid: $impayes[$bail->id] ?? [],
                debt: $this->debt($impayes[$bail->id] ?? [], $today),
                standing: $positions[$bail->id] ?? null,
                insurance: $assurance,
                insuredUntil: $jusquau,
                paymentMethod: $fait->paymentMethod,
                durationMonths: $fait->durationMonths,
                tacitRenewal: $fait->tacitRenewal,
                revisionIndex: isset($donnees['revision_index']) && is_string($donnees['revision_index']) ? $donnees['revision_index'] : null,
                nextRevisionOn: $this->revision($bail, $phase, $enVigueur, $revisions[$bail->id] ?? null, $donnees),
                noticeGivenBy: $fait->noticeGivenBy,
                noticeReasonKey: $demande?->reasonKey,
                noticeMonths: $this->noticeMonths($bail, $fait->noticeGivenBy, $demande, $donnees),
                hasSignedFile: $fait->hasSignedFile,
                isArchived: $bail->isArchived,
            );
        }

        return $cartes;
    }

    /**
     * @param  list<TenancyLineData>  $lignes
     * @param  array<string, PartyContactCardData>  $parties
     * @return array<string, PartyContactCardData>
     */
    private function present(array $lignes, LeasePartyRole $role, string $jour, array $parties): array
    {
        $presentes = [];

        foreach ($lignes as $ligne) {
            if ($ligne->role === $role->value && $ligne->validFrom <= $jour && ($ligne->validTo === null || $ligne->validTo > $jour) && isset($parties[$ligne->partyId])) {
                $presentes[$ligne->partyId] = $parties[$ligne->partyId];
            }
        }

        return $presentes;
    }

    /**
     * @param  list<LeaseTermLineData>  $lignes
     */
    private function rent(array $lignes): ?PortfolioRentData
    {
        if ($lignes === []) {
            return null;
        }

        $zero = $lignes[0]->amount->multiply(0);
        $loyer = $zero;
        $charges = $zero;
        $taxe = $zero;
        $depot = null;

        foreach ($lignes as $ligne) {
            if ($ligne->semantic === LeaseComponentSemantic::Deposit) {
                $depot = ($depot ?? $zero)->add($ligne->amount);

                continue;
            }

            if (in_array($ligne->semantic, [LeaseComponentSemantic::Rent, LeaseComponentSemantic::RentSupplement], true)) {
                $loyer = $loyer->add($ligne->amount);
            } else {
                $charges = $charges->add($ligne->amount);
            }

            $taxe = $taxe->add($ligne->amount->multiply($ligne->vatBp)->divide(10000));
        }

        return new PortfolioRentData($loyer, $charges, $taxe, $depot);
    }

    /**
     * @return array<string, list<UnpaidInstallmentData>> par bail
     */
    private function unpaid(CarbonImmutable $today): array
    {
        $parBail = [];
        $apres = null;

        do {
            $page = $this->loyers->unpaidInstallments($today, null, $apres, self::PAGE_IMPAYES);

            foreach ($page as $echeance) {
                $apres = $echeance->installmentId;

                if ($echeance->outstanding->isPositive()) {
                    $parBail[$echeance->leaseId][] = $echeance;
                }
            }
        } while (count($page) === self::PAGE_IMPAYES);

        return $parBail;
    }

    /**
     * @param  list<UnpaidInstallmentData>  $echeances
     */
    public function debt(array $echeances, CarbonImmutable $today): ?AgencyDebtData
    {
        if ($echeances === []) {
            return null;
        }

        $total = $echeances[0]->outstanding;
        $ancienne = $echeances[0]->dueDate;

        foreach (array_slice($echeances, 1) as $echeance) {
            $total = $total->add($echeance->outstanding);
            $ancienne = min($ancienne, $echeance->dueDate);
        }

        return new AgencyDebtData($total, $ancienne, (int) CarbonImmutable::parse($ancienne)->diffInDays($today->startOfDay()), count($echeances));
    }

    /**
     * L'assurance habitation n'est attendue que pour un logement dont le bail n'est ni en brouillon ni fini.
     *
     * @param  array<string, ?string>  $assurances
     * @return array{'covered'|'missing'|'expired'|'not_required', ?string}
     */
    private function insurance(LeasePhase $phase, ?UnitData $lot, array $assurances, string $bail, string $jour): array
    {
        if ($lot?->unitTypeSemantic !== UnitTypeSemantic::Residential || $phase === LeasePhase::Draft || $phase === LeasePhase::Ended) {
            return ['not_required', null];
        }

        if (! array_key_exists($bail, $assurances)) {
            return ['missing', null];
        }

        $fin = $assurances[$bail];

        return [$fin !== null && $fin < $jour ? 'expired' : 'covered', $fin];
    }

    /**
     * @param  list<LeaseTermLineData>  $lignes
     * @param  array<string, mixed>  $donnees
     */
    private function revision(LeaseData $bail, LeasePhase $phase, array $lignes, ?string $derniere, array $donnees): ?string
    {
        $indexe = array_filter($lignes, fn (LeaseTermLineData $t): bool => $t->semantic === LeaseComponentSemantic::Rent && $t->indexed);

        if ($indexe === [] || ($phase !== LeasePhase::Running && $phase !== LeasePhase::Notice)) {
            return null;
        }

        $prochaine = $this->regimes->nextRevisionDate($bail->jurisdiction, $bail->regimeKey, $bail->startsOn, $derniere, $donnees);
        $depart = $bail->noticeDepartureOn;

        return $prochaine !== null && $depart !== null && $prochaine >= $depart ? null : $prochaine;
    }

    /**
     * Préavis en mois : celui de la demande du locataire quand elle existe, sinon celui du régime.
     *
     * @param  array<string, mixed>  $donnees
     */
    private function noticeMonths(LeaseData $bail, ?string $auteur, ?NoticeRequestFactData $demande, array $donnees): ?int
    {
        if ($bail->noticeReceivedOn === null) {
            return null;
        }

        return match (true) {
            $auteur === NoticeGivenBy::Landlord->value => $this->regimes->landlordNoticeMonths($bail->jurisdiction, $bail->regimeKey, $donnees),
            $demande?->receivedOn !== null => LeaseClock::months($demande->receivedOn, $demande->earliestDepartureOn),
            default => $this->regimes->tenantNoticeMonths($bail->jurisdiction, $bail->regimeKey, $donnees),
        };
    }
}
