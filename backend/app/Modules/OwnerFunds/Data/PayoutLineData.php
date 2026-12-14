<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Data;

final readonly class PayoutLineData
{
    /**
     * Élément d'un lot de reversements ; montants en unités mineures, jamais l'IBAN.
     */
    public function __construct(
        public string $id,
        public string $batchId,
        public ?string $batchNumber,
        public string $mandantPartyId,
        public string $status,
        public ?string $exclusionReason,
        public int $net,
        public int $feesSettled,
        public ?string $bankAccountId,
        public ?string $bankLast4,
        public ?string $executedOn,
        public ?string $bankReference,
    ) {}
}
