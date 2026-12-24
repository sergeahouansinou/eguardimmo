<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\ResetOrganizationSettings;
use App\Modules\Organizations\Enums\SettingsSection;
use App\Modules\Organizations\Http\Resources\SettingsEntryResource;
use App\Modules\Organizations\Queries\OrganizationSettings;

final class ResetSettingsController
{
    public function __invoke(string $section, ResetOrganizationSettings $remise, OrganizationSettings $reglages): SettingsEntryResource
    {
        $cible = SettingsSection::from($section);
        $remise->handle([$cible]);

        return new SettingsEntryResource($reglages->find($cible));
    }
}
