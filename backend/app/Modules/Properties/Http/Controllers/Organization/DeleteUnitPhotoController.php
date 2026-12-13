<?php

declare(strict_types=1);

namespace App\Modules\Properties\Http\Controllers\Organization;

use App\Modules\Properties\Actions\DeleteUnitPhoto;
use App\Modules\Properties\Queries\Units;
use Illuminate\Http\Response;

final class DeleteUnitPhotoController
{
    public function __invoke(string $unit, string $photo, Units $units, DeleteUnitPhoto $supprimer): Response
    {
        $supprimer->handle($units->get($unit)->id, $photo);

        return response()->noContent();
    }
}
