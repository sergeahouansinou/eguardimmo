<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Leases\Enums\NoticeRequestStatus;

/**
 * Demande de congé, sans l'adresse de réexpédition ni le justificatif ; dates en Y-m-d.
 */
final readonly class NoticeRequestFactData
{
    public function __construct(
        public string $id,
        public string $leaseId,
        public string $partyId,
        public string $reasonKey,
        public NoticeRequestStatus $status,
        public string $submittedOn,
        public ?string $receivedOn,
        public string $requestedDepartureOn,
        public string $earliestDepartureOn,
    ) {}
}
