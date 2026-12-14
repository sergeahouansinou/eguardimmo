<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Funds;

use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\PayoutLineData;
use App\Modules\OwnerFunds\PublicApi\OwnerPayoutDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;

/**
 * Virements exécutés ou retournés, tous mandants ou un seul.
 */
final readonly class PayoutHistory
{
    public function __construct(
        private OwnerPayoutDirectory $reversements,
        private PartyDirectory $parties,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return array{data: list<array<string, mixed>>, meta: array{next_cursor: string|null}}
     */
    public function of(?string $mandantId, int $perPage, ?string $cursor): array
    {
        $page = $this->reversements->paid($mandantId, $perPage, $cursor);
        $devise = $this->organisations->currency();
        $cartes = $page['items'] === [] ? [] : $this->parties->contactCards(array_values(array_unique(array_map(fn (PayoutLineData $l): string => $l->mandantPartyId, $page['items']))));

        return [
            'data' => array_map(fn (PayoutLineData $l): array => [
                'id' => $l->id,
                'batch_id' => $l->batchId,
                'batch_number' => $l->batchNumber,
                'mandant' => AgencyShape::mandant($cartes[$l->mandantPartyId]),
                'status' => $l->status,
                'net' => Amount::minor($l->net, $devise),
                'fees_settled' => Amount::minor($l->feesSettled, $devise),
                'bank_last4' => $l->bankLast4,
                'executed_on' => $l->executedOn,
                'bank_reference' => $l->bankReference,
            ], $page['items']),
            'meta' => ['next_cursor' => $page['next']],
        ];
    }
}
