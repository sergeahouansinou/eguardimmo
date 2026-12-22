<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Data;

use App\Modules\Inspections\Enums\ElementCondition;

final readonly class NewElementData
{
    /**
     * @param  ?string  $meterReading  décimal à trois chiffres, point comme séparateur
     * @param  list<NewRemarkPhotoData>  $photos
     */
    public function __construct(
        public string $zone,
        public string $type,
        public ElementCondition $condition,
        public ?string $comment,
        public ?string $meterReading,
        public string $clientId,
        public array $photos,
    ) {}
}
