<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Http\ApiProblem;

/**
 * Lot d'une annonce : inconnu, d'une autre organisation ou archivé se présentent de la même façon (`listing_unit_invalid`),
 * pour ne pas révéler l'existence d'un identifiant.
 */
final readonly class ListingUnitLink
{
    public function __construct(private UnitDirectory $lots) {}

    public function attach(string $unitId, ?string $exceptListingId): void
    {
        try {
            $lot = $this->lots->find($unitId);
        } catch (ApiProblem) {
            throw ErrorCode::ListingUnitInvalid->problem();
        }

        if ($lot->isArchived) {
            throw ErrorCode::ListingUnitInvalid->problem();
        }

        $this->assertFree($unitId, $exceptListingId);
    }

    public function assertFree(string $unitId, ?string $exceptListingId): void
    {
        $prise = Listing::query()
            ->where('unit_id', $unitId)
            ->where('status', '!=', ListingStatus::Archived->value)
            ->when($exceptListingId !== null, fn ($requete) => $requete->whereKeyNot($exceptListingId))
            ->exists();

        if ($prise) {
            throw ErrorCode::ListingUnitAlreadyListed->problem();
        }
    }
}
