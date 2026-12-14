<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

use App\Modules\Organizations\Enums\Civility;

final readonly class MemberProfileData
{
    public function __construct(
        public string $firstName,
        public string $lastName,
        public ?Civility $civility,
        public ?string $jobTitle,
    ) {}
}
