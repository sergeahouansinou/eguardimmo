<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\ResetOrganizationSettings;
use App\Modules\Organizations\Enums\SettingsSection;
use App\Modules\Organizations\Http\Resources\SettingsEntryResource;
use App\Modules\Organizations\Queries\OrganizationSettings;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ResetAllSettingsController
{
    public function __invoke(ResetOrganizationSettings $remise, OrganizationSettings $reglages): AnonymousResourceCollection
    {
        $remise->handle(SettingsSection::cases());

        return SettingsEntryResource::collection($reglages->all());
    }
}
