<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Actions\CreateCatalogEntry;
use App\Modules\Inspections\Enums\CatalogKind;
use App\Modules\Inspections\Http\Requests\StoreCatalogEntryRequest;
use App\Modules\Inspections\Http\Resources\CatalogEntryResource;
use Illuminate\Http\JsonResponse;

final class StoreInspectionCatalogEntryController
{
    public function __invoke(string $kind, StoreCatalogEntryRequest $request, CreateCatalogEntry $action): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return (new CatalogEntryResource($action->handle($user, CatalogKind::from($kind), $request->name(), $request->floor())))->response()->setStatusCode(201);
    }
}
