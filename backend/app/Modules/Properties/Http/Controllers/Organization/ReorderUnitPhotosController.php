<?php

declare(strict_types=1);

namespace App\Modules\Properties\Http\Controllers\Organization;

use App\Modules\Properties\Actions\ReorderUnitPhotos;
use App\Modules\Properties\Http\Requests\ReorderUnitPhotosRequest;
use App\Modules\Properties\Queries\Units;
use Illuminate\Http\Response;

final class ReorderUnitPhotosController
{
    public function __invoke(string $unit, ReorderUnitPhotosRequest $request, Units $units, ReorderUnitPhotos $ordonner): Response
    {
        $ordonner->handle($units->get($unit)->id, $request->photoIds());

        return response()->noContent();
    }
}
