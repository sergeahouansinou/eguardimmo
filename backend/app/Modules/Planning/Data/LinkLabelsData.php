<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

use App\Modules\Properties\Data\UnitData;

final readonly class LinkLabelsData
{
    /**
     * @param  array<string, UnitData>  $units  par identifiant de lot
     * @param  array<string, string>  $properties  nom par identifiant de bien
     * @param  array<string, list<array{id: string, name: string}>>  $tenants  locataires en place par identifiant de bail
     */
    public function __construct(
        public array $units,
        public array $properties,
        public array $tenants,
    ) {}
}
