<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Http\Requests\ListSavedViewsRequest;
use App\Modules\Organizations\Http\Resources\SavedViewResource;
use App\Modules\Organizations\Queries\SavedViews;
use App\Modules\Organizations\Support\OrganizationContext;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListSavedViewsController
{
    public function __invoke(ListSavedViewsRequest $request, SavedViews $vues): AnonymousResourceCollection
    {
        return SavedViewResource::collection($vues->visible((string) OrganizationContext::member($request)->user_id, $request->screen()));
    }
}
