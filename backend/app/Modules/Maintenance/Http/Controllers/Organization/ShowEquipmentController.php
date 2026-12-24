<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Http\Resources\EquipmentResource;
use App\Modules\Maintenance\Http\Support\EquipmentPresenter;

final class ShowEquipmentController
{
    public function __invoke(string $equipment, EquipmentPresenter $presenter): EquipmentResource
    {
        return $presenter->show($equipment);
    }
}
