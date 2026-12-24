<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\UpdateOrganizationSetting;
use App\Modules\Organizations\Http\Requests\UpdateOrganizationSettingRequest;
use App\Modules\Organizations\Http\Resources\SettingsEntryResource;

final class UpdateSettingsController
{
    public function __invoke(UpdateOrganizationSettingRequest $request, UpdateOrganizationSetting $modifier): SettingsEntryResource
    {
        return new SettingsEntryResource($modifier->handle($request->section(), $request->values()));
    }
}
