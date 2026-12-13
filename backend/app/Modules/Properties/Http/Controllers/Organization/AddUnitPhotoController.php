<?php

declare(strict_types=1);

namespace App\Modules\Properties\Http\Controllers\Organization;

use App\Modules\Properties\Actions\AddUnitPhoto;
use App\Modules\Properties\Http\Requests\AddUnitPhotoRequest;
use App\Modules\Properties\Http\Resources\UnitPhotoResource;
use App\Modules\Properties\Queries\UnitPhotos;
use App\Modules\Properties\Queries\Units;
use Illuminate\Http\JsonResponse;

final class AddUnitPhotoController
{
    public function __invoke(string $unit, AddUnitPhotoRequest $request, Units $units, AddUnitPhoto $ajouter, UnitPhotos $photos): JsonResponse
    {
        $photo = $ajouter->handle($units->get($unit), $request->photo(), $request->caption());

        return (new UnitPhotoResource($photos->one($photo)))->response()->setStatusCode(201);
    }
}
