<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\CreateEquipment;
use App\Modules\Maintenance\Http\Requests\StoreEquipmentRequest;
use App\Modules\Maintenance\Http\Support\EquipmentPresenter;
use App\Modules\Maintenance\Support\Operators;
use Illuminate\Http\JsonResponse;

final class StoreEquipmentController
{
    public function __invoke(StoreEquipmentRequest $request, CreateEquipment $creation, EquipmentPresenter $presenter, Operators $operateurs): JsonResponse
    {
        $resultat = $creation->handle($request->toData(), 'team:'.$operateurs->userId());

        return $presenter->show($resultat['equipment']->id)->response()->setStatusCode($resultat['replayed'] ? 200 : 201);
    }
}
