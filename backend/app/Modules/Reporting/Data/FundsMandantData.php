<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Parties\Data\PartyContactCardData;

final readonly class FundsMandantData
{
    /**
     * @param  list<array{id: string, reference: string}>  $mandates  mandats en cours
     * @param  list<string>  $unitIds  lots des mandats en cours
     * @param  string|null  $scheduledOn  prochain jour de reversement convenu
     */
    public function __construct(
        public PartyContactCardData $party,
        public array $mandates,
        public array $unitIds,
        public ?string $scheduledOn,
        public bool $toRenew,
    ) {}
}
