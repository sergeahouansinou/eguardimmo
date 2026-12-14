<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

final readonly class SupplierBillData
{
    /**
     * Montants en unités mineures.
     */
    public function __construct(
        public string $invoiceId,
        public string $interventionId,
        public string $interventionTitle,
        public ?string $propertyId,
        public ?string $unitId,
        public ?string $mandantPartyId,
        public string $supplierPartyId,
        public string $number,
        public string $invoiceOn,
        public ?string $dueOn,
        public string $natureTermId,
        public string $currency,
        public int $gross,
        public int $outstanding,
    ) {}
}
