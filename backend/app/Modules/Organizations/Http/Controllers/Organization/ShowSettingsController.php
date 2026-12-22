<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Enums\SettingsSection;
use App\Modules\Organizations\Http\Resources\SettingsEntryResource;
use App\Modules\Organizations\Queries\OrganizationSettings;

final class ShowSettingsController
{
    public function __invoke(string $section, OrganizationSettings $reglages): SettingsEntryResource
    {
        return new SettingsEntryResource($reglages->find(SettingsSection::from($section)));
    }
}
