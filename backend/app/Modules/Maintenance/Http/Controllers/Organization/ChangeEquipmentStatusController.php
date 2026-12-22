<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\ChangeEquipmentStatus;
use App\Modules\Maintenance\Http\Requests\ChangeEquipmentStatusRequest;
use App\Modules\Maintenance\Http\Resources\EquipmentResource;
use App\Modules\Maintenance\Http\Support\EquipmentPresenter;

final class ChangeEquipmentStatusController
{
    public function __invoke(string $equipment, ChangeEquipmentStatusRequest $request, ChangeEquipmentStatus $action, EquipmentPresenter $presenter): EquipmentResource
    {
        $action->handle($equipment, $request->status(), $request->lockVersion());

        return $presenter->show($equipment);
    }
}
