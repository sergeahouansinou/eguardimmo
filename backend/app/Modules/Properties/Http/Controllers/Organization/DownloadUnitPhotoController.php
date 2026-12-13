<?php

declare(strict_types=1);

namespace App\Modules\Properties\Http\Controllers\Organization;

use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Properties\Queries\UnitPhotos;
use App\Modules\Properties\Queries\Units;
use Symfony\Component\HttpFoundation\StreamedResponse;

final class DownloadUnitPhotoController
{
    public function __invoke(string $unit, string $photo, Units $units, UnitPhotos $photos, DocumentStore $documents): StreamedResponse
    {
        $reponse = $documents->stream($photos->get($units->get($unit)->id, $photo)->stored_file_id);
        $reponse->headers->set('Content-Disposition', 'inline');

        return $reponse;
    }
}
