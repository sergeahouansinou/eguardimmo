<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

final readonly class UpdatePublicProfileData
{
    public function __construct(
        public bool $listed,
        public bool $showPhone,
        public bool $showEmail,
    ) {}
}
