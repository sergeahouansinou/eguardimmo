<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\UpdateSavedView;
use App\Modules\Organizations\Http\Requests\UpdateSavedViewRequest;
use App\Modules\Organizations\Http\Resources\SavedViewResource;
use App\Modules\Organizations\Queries\SavedViews;
use App\Modules\Organizations\Support\OrganizationContext;

final class UpdateSavedViewController
{
    public function __invoke(UpdateSavedViewRequest $request, string $savedView, SavedViews $vues, UpdateSavedView $modifier): SavedViewResource
    {
        $membre = OrganizationContext::member($request);

        return new SavedViewResource($modifier->handle($vues->find((string) $membre->user_id, $savedView), $membre, $request->toData()));
    }
}
