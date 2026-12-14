<?php

declare(strict_types=1);

namespace App\Modules\Parties\Data;

use App\Modules\Parties\Enums\PartyKind;

final readonly class PartyContactCardData
{
    /**
     * @param  array{line1: string, line2?: string|null, postal_code: string, city: string, country: string}|null  $address
     */
    public function __construct(
        public string $id,
        public string $displayName,
        public PartyKind $kind,
        public ?string $legalFormKey,
        public ?string $legalFormLabel,
        public ?string $email,
        public ?string $phone,
        public ?array $address,
        public bool $isArchived,
    ) {}
}
