<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Http\Resources\SettingsEntryResource;
use App\Modules\Organizations\Queries\OrganizationSettings;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListSettingsController
{
    public function __invoke(OrganizationSettings $reglages): AnonymousResourceCollection
    {
        return SettingsEntryResource::collection($reglages->all());
    }
}
