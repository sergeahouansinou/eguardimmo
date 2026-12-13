<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\RemoveOrganizationLogo;
use App\Modules\Organizations\Http\Resources\OrganizationResource;
use App\Modules\Organizations\Support\OrganizationContext;
use Illuminate\Http\Request;

final class RemoveLogoController
{
    public function __invoke(Request $request, RemoveOrganizationLogo $retirer): OrganizationResource
    {
        return new OrganizationResource($retirer->handle(OrganizationContext::organization($request)));
    }
}
