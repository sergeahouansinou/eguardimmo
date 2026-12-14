<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\UpdateMemberProfile;
use App\Modules\Organizations\Http\Requests\UpdateMemberProfileRequest;
use App\Modules\Organizations\Http\Resources\MemberResource;
use App\Modules\Organizations\Support\OrganizationContext;

final class UpdateMemberProfileController
{
    public function __invoke(UpdateMemberProfileRequest $request, UpdateMemberProfile $modifier): MemberResource
    {
        return new MemberResource($modifier->handle(OrganizationContext::member($request), $request->toData()));
    }
}
