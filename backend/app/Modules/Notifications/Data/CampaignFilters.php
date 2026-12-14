<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Data;

use App\Modules\Notifications\Enums\CampaignAudience;
use App\Modules\Notifications\Enums\CampaignStatus;

final readonly class CampaignFilters
{
    /**
     * @param  'all'|'month'|'quarter'|'year'  $period
     * @param  'all'|'subject'|'body'  $searchIn
     * @param  ?int  $page  pagination numérotée ; null garde la pagination par curseur
     * @param  'subject'|'status'|null  $sort
     */
    public function __construct(
        public ?CampaignStatus $status = null,
        public ?string $search = null,
        public ?string $buildingId = null,
        public string $period = 'all',
        public ?CampaignAudience $audience = null,
        public string $searchIn = 'subject',
        public ?int $page = null,
        public ?string $sort = null,
        public bool $descending = false,
    ) {}
}
