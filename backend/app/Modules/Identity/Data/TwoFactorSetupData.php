<?php

declare(strict_types=1);

namespace App\Modules\Identity\Data;

use Carbon\CarbonImmutable;
use SensitiveParameter;

final readonly class TwoFactorSetupData
{
    public function __construct(
        #[SensitiveParameter] public string $secret,
        public string $otpauthUri,
        public string $qrSvg,
        public CarbonImmutable $expiresAt,
    ) {}
}
