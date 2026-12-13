<?php

declare(strict_types=1);

namespace App\Modules\Properties\Http\Controllers\Organization;

use App\Modules\Properties\Actions\UpdateUnitPhoto;
use App\Modules\Properties\Http\Requests\UpdateUnitPhotoRequest;
use App\Modules\Properties\Http\Resources\UnitPhotoResource;
use App\Modules\Properties\Queries\UnitPhotos;
use App\Modules\Properties\Queries\Units;

final class UpdateUnitPhotoController
{
    public function __invoke(string $unit, string $photo, UpdateUnitPhotoRequest $request, Units $units, UpdateUnitPhoto $modifier, UnitPhotos $photos): UnitPhotoResource
    {
        return new UnitPhotoResource($photos->one($modifier->handle($units->get($unit)->id, $photo, $request->toData())));
    }
}
