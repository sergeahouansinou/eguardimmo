<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

use App\Modules\Planning\Enums\ServiceType;

final readonly class NewServiceData
{
    /**
     * @param  list<int>  $recurrenceDays  jours ISO 1 à 7 ; vide pour un service ponctuel
     */
    public function __construct(
        public string $name,
        public ServiceType $type,
        public string $startTime,
        public string $endTime,
        public ?string $color,
        public array $recurrenceDays,
        public ?string $description,
    ) {}
}
