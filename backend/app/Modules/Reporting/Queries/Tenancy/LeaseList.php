<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Tenancy;

use App\Modules\Leases\Enums\LeasePhase;
use App\Modules\Leases\Enums\LettingKind;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\Data\PartyContactCardData;
use App\Modules\Reporting\Data\AgencyPageData;
use App\Modules\Reporting\Data\LeaseCardData;
use App\Modules\Reporting\Data\LeaseListFilters;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\LeaseClock;
use App\Modules\Reporting\Support\Listing;
use Carbon\CarbonImmutable;

final readonly class LeaseList
{
    public const array VIEWS = ['running', 'late', 'notice', 'to_revise', 'ended', 'upcoming', 'draft', 'archived', 'all'];

    public const array STATES = ['up_to_date', 'late', 'notice', 'upcoming', 'ended', 'draft'];

    public const int REVISION_DAYS = 60;

    public const int END_MONTHS = 6;

    public function __construct(
        private LeaseBook $carnet,
        private OrganizationDirectory $organisations,
    ) {}

    public static function state(LeaseCardData $bail): string
    {
        return match (true) {
            $bail->phase === LeasePhase::Draft => 'draft',
            $bail->phase === LeasePhase::Ended => 'ended',
            $bail->phase === LeasePhase::Upcoming => 'upcoming',
            $bail->debt !== null => 'late',
            $bail->phase === LeasePhase::Notice => 'notice',
            default => 'up_to_date',
        };
    }

    /**
     * @return AgencyPageData<LeaseCardData>
     */
    public function of(LeaseListFilters $filtres, CarbonImmutable $today): AgencyPageData
    {
        $tous = array_values($this->carnet->of($today));
        $retenus = array_values(array_filter($tous, fn (LeaseCardData $b): bool => $this->matches($b, $filtres)));
        $comptes = [];

        foreach (self::VIEWS as $vue) {
            $comptes[$vue] = count(array_filter($retenus, fn (LeaseCardData $b): bool => $this->inView($b, $vue, $today)));
        }

        $lignes = array_values(array_filter($retenus, fn (LeaseCardData $b): bool => $this->inView($b, $filtres->view, $today)));
        usort($lignes, fn (LeaseCardData $a, LeaseCardData $b): int => Listing::compare($this->sortKey($a, $filtres->sort), $this->sortKey($b, $filtres->sort), $filtres->descending)
            ?: Listing::compare($a->lease->reference, $b->lease->reference, false));

        return new AgencyPageData(
            rows: array_slice($lignes, ($filtres->page - 1) * $filtres->perPage, $filtres->perPage),
            meta: Listing::meta($filtres->page, $filtres->perPage, count($lignes), $today->toDateString()),
            counts: $comptes,
            kpis: $this->kpis($tous, $today),
            facets: $this->facets($tous),
        );
    }

    private function running(LeaseCardData $bail): bool
    {
        return ! $bail->isArchived && ($bail->phase === LeasePhase::Running || $bail->phase === LeasePhase::Notice);
    }

    private function toRevise(LeaseCardData $bail, CarbonImmutable $today): bool
    {
        return $this->running($bail) && $bail->nextRevisionOn !== null && $bail->nextRevisionOn <= $today->addDays(self::REVISION_DAYS)->toDateString();
    }

    private function endsSoon(LeaseCardData $bail, CarbonImmutable $today): bool
    {
        $fin = LeaseClock::lastDay($bail->effectiveEnd);

        return $this->running($bail) && $fin !== null && $fin <= $today->addMonthsNoOverflow(self::END_MONTHS)->toDateString();
    }

    private function inView(LeaseCardData $bail, string $vue, CarbonImmutable $today): bool
    {
        if ($vue === 'archived') {
            return $bail->isArchived;
        }

        return ! $bail->isArchived && match ($vue) {
            'running' => $this->running($bail),
            'late' => $this->running($bail) && $bail->debt !== null,
            'notice' => $bail->phase === LeasePhase::Notice,
            'to_revise' => $this->toRevise($bail, $today),
            'ended' => $bail->phase === LeasePhase::Ended,
            'upcoming' => $bail->phase === LeasePhase::Upcoming,
            'draft' => $bail->phase === LeasePhase::Draft,
            default => true,
        };
    }

    private function matches(LeaseCardData $bail, LeaseListFilters $f): bool
    {
        $lot = $bail->unit;
        $textes = [
            'reference' => [$bail->lease->reference],
            'tenant' => array_values(array_map(fn (PartyContactCardData $p): string => $p->displayName, $bail->tenants)),
            'address' => $lot === null ? [] : [$lot->reference, $lot->propertyName, $lot->address['line1'], $lot->address['city'], $lot->address['postal_code']],
        ];
        $cherches = $f->searchIn === 'all' ? array_merge(...array_values($textes)) : $textes[$f->searchIn];
        $fin = LeaseClock::lastDay($bail->effectiveEnd);

        return ($f->search === null || Listing::found($cherches, $f->search))
            && ($f->letting === null || $bail->letting?->value === $f->letting)
            && ($f->state === null || self::state($bail) === $f->state)
            && ($f->endFrom === null || ($fin !== null && $fin >= $f->endFrom))
            && ($f->endTo === null || ($fin !== null && $fin <= $f->endTo))
            && ($f->mandantId === null || $bail->mandant?->id === $f->mandantId)
            && ($f->tenantId === null || isset($bail->tenants[$f->tenantId]))
            && ($f->propertyId === null || $lot?->propertyId === $f->propertyId);
    }

    private function sortKey(LeaseCardData $bail, string $tri): int|string|null
    {
        return match ($tri) {
            'end' => $bail->effectiveEnd,
            'start' => $bail->lease->startsOn,
            'rent' => $bail->rent === null ? null : (int) $bail->rent->total()->getAmount(),
            'debt' => $bail->debt === null ? null : (int) $bail->debt->amount->getAmount(),
            'unit' => $bail->unit === null ? null : Listing::plain($bail->unit->propertyName.' '.$bail->unit->reference),
            'tenant' => $bail->tenants === [] ? null : Listing::plain(array_values($bail->tenants)[0]->displayName),
            default => $bail->lease->reference,
        };
    }

    /**
     * Sur toute l'organisation, filtres non appliqués.
     *
     * @param  list<LeaseCardData>  $baux
     * @return array<string, mixed>
     */
    private function kpis(array $baux, CarbonImmutable $today): array
    {
        $enCours = array_values(array_filter($baux, fn (LeaseCardData $b): bool => $this->running($b)));
        $type = fn (?LettingKind $sorte): int => count(array_filter($enCours, fn (LeaseCardData $b): bool => $b->letting === $sorte));
        $aReviser = array_values(array_filter($enCours, fn (LeaseCardData $b): bool => $this->toRevise($b, $today)));
        $finissants = array_values(array_filter($enCours, fn (LeaseCardData $b): bool => $this->endsSoon($b, $today)));
        usort($aReviser, fn (LeaseCardData $a, LeaseCardData $b): int => $a->nextRevisionOn <=> $b->nextRevisionOn);
        usort($finissants, fn (LeaseCardData $a, LeaseCardData $b): int => $a->effectiveEnd <=> $b->effectiveEnd);
        $endettes = array_filter($enCours, fn (LeaseCardData $b): bool => $b->debt !== null);
        $bref = fn (LeaseCardData $b, ?string $le): array => [
            'id' => $b->lease->id,
            'reference' => $b->lease->reference,
            'tenants' => array_values(array_map(fn (PartyContactCardData $p): string => $p->displayName, $b->tenants)),
            'on' => $le,
        ];

        return [
            'running' => ['total' => count($enCours), 'furnished' => $type(LettingKind::Furnished), 'unfurnished' => $type(LettingKind::Unfurnished), 'other' => $type(null)],
            'revisions' => ['count' => count($aReviser), 'within_days' => self::REVISION_DAYS, 'leases' => array_map(fn (LeaseCardData $b): array => $bref($b, $b->nextRevisionOn), array_slice($aReviser, 0, 5))],
            'ending' => ['count' => count($finissants), 'within_months' => self::END_MONTHS, 'leases' => array_map(fn (LeaseCardData $b): array => $bref($b, LeaseClock::lastDay($b->effectiveEnd)), array_slice($finissants, 0, 5))],
            'debt' => [
                'count' => count($endettes),
                'amount' => Amount::of(Amount::sum(array_map(fn (LeaseCardData $b) => $b->debt?->amount, $endettes), $this->organisations->currency())),
            ],
        ];
    }

    /**
     * @param  list<LeaseCardData>  $baux
     * @return array<string, mixed>
     */
    private function facets(array $baux): array
    {
        $mandants = [];
        $immeubles = [];
        $locataires = [];

        foreach ($baux as $bail) {
            if ($bail->mandant !== null) {
                $mandants[$bail->mandant->id] = $bail->mandant->displayName;
            }

            if ($bail->unit !== null) {
                $immeubles[$bail->unit->propertyId] = $bail->unit->propertyName;
            }

            foreach ($bail->tenants as $locataire) {
                $locataires[$locataire->id] = $locataire->displayName;
            }
        }

        return ['mandants' => Listing::options($mandants), 'properties' => Listing::options($immeubles), 'tenants' => Listing::options($locataires)];
    }
}
