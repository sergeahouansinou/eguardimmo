<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Http\Requests\ListEquipmentRequest;
use App\Modules\Maintenance\Http\Resources\EquipmentPageResource;
use App\Modules\Maintenance\Queries\Equipments;

final class ListEquipmentController
{
    public function __invoke(ListEquipmentRequest $request, Equipments $equipements): EquipmentPageResource
    {
        $page = $equipements->page($request->filters());

        return new EquipmentPageResource($page, $equipements->lookups($page->getCollection()));
    }
}
