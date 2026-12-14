<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\DeleteSavedView;
use App\Modules\Organizations\Queries\SavedViews;
use App\Modules\Organizations\Support\OrganizationContext;
use App\Modules\Organizations\Support\SavedViewRights;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

final class DestroySavedViewController
{
    public function __invoke(Request $request, string $savedView, SavedViews $vues, DeleteSavedView $supprimer): Response
    {
        $membre = OrganizationContext::member($request);
        $vue = $vues->find((string) $membre->user_id, $savedView);
        SavedViewRights::ensureManageable($vue, $membre);
        $supprimer->handle($vue);

        return response()->noContent();
    }
}
