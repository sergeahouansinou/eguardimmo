<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Resources;

use App\Modules\Reporting\Data\PortfolioRowData;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Money\Money;

/**
 * @property PortfolioRowData $resource
 */
final class PortfolioRowResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $ligne = $this->resource;
        $lot = $ligne->unit->unit;
        $mandat = $ligne->mandate;

        return [
            'unit' => [
                'id' => $lot->id,
                'reference' => $lot->reference,
                'property' => ['id' => $lot->propertyId, 'name' => $lot->propertyName],
                'address' => $lot->address,
                'unit_type' => [
                    'id' => $lot->unitTypeTermId,
                    'key' => $lot->unitTypeKey,
                    'label' => $ligne->unit->unitTypeLabel,
                    'semantic_key' => $lot->unitTypeSemantic?->value,
                ],
                'surface_hundredths' => $lot->surfaceHundredths,
                'floor' => $lot->floor,
                'characteristics' => (object) $ligne->unit->characteristics,
                'cover_photo_id' => $ligne->unit->coverPhotoId,
                'photo_count' => $ligne->unit->photoCount,
                'is_archived' => $lot->isArchived,
            ],
            'occupancy' => $ligne->occupancy(),
            'state' => $ligne->state(),
            'lease' => $ligne->lease === null ? null : [
                'id' => $ligne->lease->id,
                'reference' => $ligne->lease->reference,
                'letting' => $ligne->letting()?->value,
                'is_main_unit' => $ligne->isMainUnit,
                'start_date' => $ligne->lease->startsOn,
                'end_date' => $ligne->lease->endsOn === null ? null : CarbonImmutable::parse($ligne->lease->endsOn)->subDay()->toDateString(),
                'departure_on' => $ligne->lease->noticeDepartureOn,
            ],
            'tenants' => array_map(fn (string $id, string $nom): array => ['id' => $id, 'display_name' => $nom], array_keys($ligne->tenants), array_values($ligne->tenants)),
            'mandate' => $mandat === null ? null : [
                'id' => $mandat->coverage->mandateId,
                'reference' => $mandat->coverage->reference,
                'status' => $mandat->coverage->status->value,
                'end_date' => $mandat->endDate,
                'to_renew' => $mandat->toRenew,
                'mandant' => ['id' => $mandat->coverage->mandantPartyId, 'display_name' => $mandat->mandantName],
                'fee' => [
                    'kind' => $mandat->coverage->feeKind->value,
                    'basis_points' => $mandat->coverage->feeBasisPoints,
                    'flat_amount' => $mandat->coverage->feeFlatAmount === null ? null : ['amount' => $mandat->coverage->feeFlatAmount, 'currency' => $mandat->coverage->currency],
                    'base' => $mandat->coverage->feeBase?->value,
                    'tax_mode' => $mandat->coverage->feeTaxMode->value,
                ],
            ],
            'rent' => $ligne->rent === null ? null : [
                'rent' => self::money($ligne->rent->rent),
                'charges' => self::money($ligne->rent->charges),
                'vat' => self::money($ligne->rent->vat),
                'total' => self::money($ligne->rent->total()),
                'deposit' => $ligne->rent->deposit === null ? null : self::money($ligne->rent->deposit),
            ],
            'debt' => $ligne->debt === null ? null : [
                'amount' => self::money($ligne->debt->amount),
                'oldest_due_date' => $ligne->debt->oldestDueDate,
                'days_late' => $ligne->debt->daysLate,
                'installments' => $ligne->debt->installments,
            ],
        ];
    }

    /**
     * @return array{amount: int, currency: string}
     */
    public static function money(Money $montant): array
    {
        return ['amount' => (int) $montant->getAmount(), 'currency' => $montant->getCurrency()->getCode()];
    }
}
