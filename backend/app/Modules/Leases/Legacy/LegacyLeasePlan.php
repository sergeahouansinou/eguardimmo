<?php

declare(strict_types=1);

namespace App\Modules\Leases\Legacy;

use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Enums\NoticeGivenBy;
use Carbon\CarbonImmutable;

final readonly class LegacyLeasePlan
{
    /**
     * @param  string  $startsOn  Y-m-d
     * @param  ?string  $endsOn  Y-m-d, exclu
     * @param  list<string>  $tenantPartyIds  locataire principal d'abord
     * @param  array<string, int>  $amounts  unités mineures par clé de composante
     * @param  array{received: string, by: NoticeGivenBy, departure: string, reason: string}|null  $notice
     * @param  list<string>  $anomalies
     */
    public function __construct(
        public CarbonImmutable $createdAt,
        public CarbonImmutable $updatedAt,
        public string $jurisdiction,
        public string $regimeKey,
        public LeaseStatus $status,
        public string $startsOn,
        public ?string $endsOn,
        public int $durationMonths,
        public bool $tacitRenewal,
        public int $dueDay,
        public string $currency,
        public string $unitId,
        public array $tenantPartyIds,
        public array $amounts,
        public ?array $notice,
        public ?string $note,
        public ?string $authorId,
        public array $anomalies,
    ) {}
}
