<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Data;

use App\Modules\Documents\Data\FileSource;

final readonly class ClosingData
{
    /**
     * @param  list<array{name: string, capacity: string, date: string, outcome: string, refusal_reason: string|null}>  $signatories
     * @param  array{first_name: string, last_name: string, email: string}  $client
     */
    public function __construct(
        public int $lockVersion,
        public FileSource $report,
        public string $reportName,
        public array $signatories,
        public array $client,
        public ?NewRemarkPhotoData $identityPhoto,
    ) {}
}
