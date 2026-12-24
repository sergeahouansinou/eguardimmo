<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Actions\DeleteCatalogEntry;
use App\Modules\Inspections\Enums\CatalogKind;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

final class DeleteInspectionCatalogEntryController
{
    public function __invoke(string $entry, string $kind, Request $request, DeleteCatalogEntry $action): Response
    {
        /** @var User $user */
        $user = $request->user();
        $action->handle($user, CatalogKind::from($kind), $entry);

        return new Response(status: 204);
    }
}
