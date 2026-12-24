<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Controllers\Organization;

use App\Modules\Inspections\Enums\CatalogKind;
use App\Modules\Inspections\Http\Resources\CatalogEntryResource;
use App\Modules\Inspections\Queries\InspectionCatalogs;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListInspectionCatalogController
{
    public function __invoke(string $kind, InspectionCatalogs $catalogues): AnonymousResourceCollection
    {
        return CatalogEntryResource::collection($catalogues->list(CatalogKind::from($kind)));
    }
}
