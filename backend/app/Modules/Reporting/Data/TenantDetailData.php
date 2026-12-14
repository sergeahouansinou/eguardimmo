<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class TenantDetailData
{
    /**
     * @param  list<LeaseCardData>  $leases  le bail principal d'abord, puis du plus récent au plus ancien
     * @param  array{total: int, paid: int, settled_on: array<string, string>}|null  $installments  du bail principal
     * @param  array{leases: int, documents: int, messages: int}  $counts
     */
    public function __construct(
        public TenantRowData $row,
        public bool $portalActive,
        public ?string $ibanLast4,
        public int $paidOnTime,
        public int $fallenDue,
        public array $leases,
        public ?array $installments,
        public array $counts,
    ) {}
}
