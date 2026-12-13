<?php

declare(strict_types=1);

namespace App\Modules\Properties\Http\Controllers\Organization;

use App\Modules\Properties\Http\Resources\UnitPhotoResource;
use App\Modules\Properties\Queries\UnitPhotos;
use App\Modules\Properties\Queries\Units;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListUnitPhotosController
{
    public function __invoke(string $unit, Units $units, UnitPhotos $photos): AnonymousResourceCollection
    {
        return UnitPhotoResource::collection($photos->ofUnit($units->get($unit)->id));
    }
}
