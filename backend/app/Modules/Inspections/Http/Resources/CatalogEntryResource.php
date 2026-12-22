<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Resources;

use App\Modules\Inspections\Data\CatalogEntryData;
use App\Modules\Inspections\Enums\CatalogKind;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property CatalogEntryData $resource
 */
final class CatalogEntryResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $entree = $this->resource;
        $commun = ['id' => $entree->id, 'name' => $entree->name];

        return $entree->kind === CatalogKind::Zone
            ? [...$commun, 'floor' => $entree->floor ?? 0, 'system' => $entree->system]
            : [...$commun, 'system' => $entree->system];
    }
}
