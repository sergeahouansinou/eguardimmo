<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\ReplaceOrganizationLogo;
use App\Modules\Organizations\Http\Requests\UploadLogoRequest;
use App\Modules\Organizations\Http\Resources\OrganizationResource;
use App\Modules\Organizations\Support\OrganizationContext;

final class UploadLogoController
{
    public function __invoke(UploadLogoRequest $request, ReplaceOrganizationLogo $remplacer): OrganizationResource
    {
        return new OrganizationResource($remplacer->handle(OrganizationContext::organization($request), $request->logo()->getRealPath()));
    }
}
