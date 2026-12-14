<?php

declare(strict_types=1);

namespace App\Modules\Rent\Data;

use App\Modules\Rent\Enums\PaymentMethod;
use App\Modules\Rent\Enums\PaymentStatus;
use Money\Money;

final readonly class ReceivedPaymentData
{
    /**
     * @param  string  $receivedOn  Y-m-d
     * @param  list<ReceivedAllocationData>  $allocations  vide pour une avance pure
     */
    public function __construct(
        public string $id,
        public string $leaseId,
        public ?string $partyId,
        public PaymentStatus $status,
        public PaymentMethod $method,
        public Money $amount,
        public string $receivedOn,
        public ?string $reference,
        public ?string $ledgerEntryId,
        public bool $online,
        public ?string $cancelledOn,
        public ?string $cancellationReason,
        public array $allocations,
    ) {}
}
