<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Actions\UpdateCatalogEntry;
use App\Modules\Inspections\Enums\CatalogKind;
use App\Modules\Inspections\Http\Requests\UpdateCatalogEntryRequest;
use App\Modules\Inspections\Http\Resources\CatalogEntryResource;

final class UpdateInspectionCatalogEntryController
{
    public function __invoke(string $entry, string $kind, UpdateCatalogEntryRequest $request, UpdateCatalogEntry $action): CatalogEntryResource
    {
        /** @var User $user */
        $user = $request->user();

        return new CatalogEntryResource($action->handle($user, CatalogKind::from($kind), $entry, $request->changes()));
    }
}
