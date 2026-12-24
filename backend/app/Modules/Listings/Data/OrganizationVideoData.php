<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\VideoStatus;
use Carbon\CarbonImmutable;

final readonly class OrganizationVideoData
{
    public function __construct(
        public string $id,
        public string $ref,
        public string $listingId,
        public ?string $caption,
        public int $durationSeconds,
        public int $sizeBytes,
        public VideoStatus $status,
        public bool $hasPoster,
        public int $likes,
        public int $comments,
        public int $saves,
        public int $shares,
        public CarbonImmutable $createdAt,
    ) {}
}
