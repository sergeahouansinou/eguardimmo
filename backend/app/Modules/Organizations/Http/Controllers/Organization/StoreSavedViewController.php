<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\CreateSavedView;
use App\Modules\Organizations\Http\Requests\StoreSavedViewRequest;
use App\Modules\Organizations\Http\Resources\SavedViewResource;
use App\Modules\Organizations\Support\OrganizationContext;

final class StoreSavedViewController
{
    public function __invoke(StoreSavedViewRequest $request, CreateSavedView $creer): SavedViewResource
    {
        return new SavedViewResource($creer->handle(OrganizationContext::member($request), $request->toData()));
    }
}
