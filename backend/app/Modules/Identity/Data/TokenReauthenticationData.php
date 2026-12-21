<?php

declare(strict_types=1);

namespace App\Modules\Identity\Data;

use Carbon\CarbonImmutable;

final readonly class TokenReauthenticationData
{
    public function __construct(
        public string $method,
        public CarbonImmutable $confirmedAt,
        public CarbonImmutable $expiresAt,
    ) {}
}
