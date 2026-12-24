<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers;

use App\Modules\Organizations\Actions\ResubmitOrganizationApplication;
use App\Modules\Organizations\Http\Requests\ResubmitOrganizationApplicationRequest;
use App\Modules\Organizations\Http\Resources\OrganizationApplicationResource;

final class ResubmitOrganizationApplicationController
{
    public function __invoke(ResubmitOrganizationApplicationRequest $request, ResubmitOrganizationApplication $renvoyer): OrganizationApplicationResource
    {
        return new OrganizationApplicationResource($renvoyer->handle($request->application(), $request->toData(), $request->applicationFiles()));
    }
}
