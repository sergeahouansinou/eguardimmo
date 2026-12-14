<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use App\Modules\Parties\Data\PartyContactCardData;
use App\Modules\Reporting\Data\AgencyPageData;
use App\Modules\Reporting\Data\LeaseCardData;
use App\Modules\Reporting\Data\PortfolioRentData;
use App\Modules\Reporting\Queries\Tenancy\LeaseList;
use Illuminate\Http\JsonResponse;

/**
 * Formes communes des réponses de la location (locataires, baux, congés, états des lieux).
 */
final class TenancyShape
{
    /**
     * @template TRow
     *
     * @param  AgencyPageData<TRow>  $page
     * @param  callable(TRow): array<string, mixed>  $ligne
     */
    public static function page(AgencyPageData $page, callable $ligne): JsonResponse
    {
        return response()->json([
            'data' => array_map($ligne, $page->rows),
            'meta' => $page->meta,
            'counts' => $page->counts,
            'kpis' => (object) $page->kpis,
            'facets' => (object) $page->facets,
        ]);
    }

    /**
     * @param  array<string, PartyContactCardData>  $parties
     * @return list<array{id: string, display_name: string}>
     */
    public static function parties(array $parties): array
    {
        return array_values(array_map(fn (PartyContactCardData $p): array => ['id' => $p->id, 'display_name' => $p->displayName], $parties));
    }

    /**
     * @return array<string, mixed>|null
     */
    public static function unit(LeaseCardData $bail): ?array
    {
        $lot = $bail->unit;

        return $lot === null ? null : [
            'id' => $lot->id,
            'reference' => $lot->reference,
            'property' => ['id' => $lot->propertyId, 'name' => $lot->propertyName],
            'address' => $lot->address,
            'unit_type' => ['key' => $lot->unitTypeKey, 'semantic_key' => $lot->unitTypeSemantic?->value],
            'surface_hundredths' => $lot->surfaceHundredths,
            'floor' => $lot->floor,
        ];
    }

    /**
     * @return array<string, mixed>|null
     */
    public static function rent(?PortfolioRentData $loyer): ?array
    {
        return $loyer === null ? null : [
            'rent' => Amount::of($loyer->rent),
            'charges' => Amount::of($loyer->charges),
            'vat' => Amount::of($loyer->vat),
            'total' => Amount::of($loyer->total()),
            'deposit' => $loyer->deposit === null ? null : Amount::of($loyer->deposit),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public static function lease(LeaseCardData $bail): array
    {
        return [
            'id' => $bail->lease->id,
            'reference' => $bail->lease->reference,
            'phase' => $bail->phase->value,
            'state' => LeaseList::state($bail),
            'letting' => $bail->letting?->value,
            'regime_key' => $bail->lease->regimeKey,
            'start_date' => $bail->lease->startsOn,
            'end_date' => LeaseClock::lastDay($bail->effectiveEnd),
            'departure_on' => $bail->lease->noticeDepartureOn,
            'currency' => $bail->lease->currency,
            'is_archived' => $bail->isArchived,
        ];
    }

    /**
     * @return array<string, mixed>|null
     */
    public static function mandate(LeaseCardData $bail): ?array
    {
        $mandat = $bail->mandate;

        return $mandat === null ? null : [
            'id' => $mandat->mandateId,
            'reference' => $mandat->reference,
            'status' => $mandat->status->value,
            'fee' => [
                'kind' => $mandat->feeKind->value,
                'basis_points' => $mandat->feeBasisPoints,
                'flat_amount' => $mandat->feeFlatAmount === null ? null : ['amount' => $mandat->feeFlatAmount, 'currency' => $mandat->currency],
                'base' => $mandat->feeBase?->value,
                'tax_mode' => $mandat->feeTaxMode->value,
            ],
        ];
    }

    /**
     * @return array{id: string, display_name: string}|null
     */
    public static function party(?PartyContactCardData $partie): ?array
    {
        return $partie === null ? null : ['id' => $partie->id, 'display_name' => $partie->displayName];
    }

    /**
     * @return array{state: string, until: string|null}
     */
    public static function insurance(LeaseCardData $bail): array
    {
        return ['state' => $bail->insurance, 'until' => $bail->insuredUntil];
    }
}
