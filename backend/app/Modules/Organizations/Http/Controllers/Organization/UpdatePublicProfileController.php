<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\UpdatePublicProfile;
use App\Modules\Organizations\Http\Requests\UpdatePublicProfileRequest;
use App\Modules\Organizations\Http\Resources\PublicProfileResource;
use App\Modules\Organizations\Support\OrganizationContext;

final class UpdatePublicProfileController
{
    public function __invoke(UpdatePublicProfileRequest $request, UpdatePublicProfile $modifier): PublicProfileResource
    {
        return new PublicProfileResource($modifier->handle(OrganizationContext::organization($request), $request->toData()));
    }
}
