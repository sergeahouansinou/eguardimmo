<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support;

use App\Modules\Accounting\Data\ExportFileData;
use Illuminate\Http\Response;

final class ExportResponse
{
    public static function make(ExportFileData $fichier): Response
    {
        return response($fichier->content, 200, [
            'Content-Type' => $fichier->mimeType,
            'Content-Disposition' => 'attachment; filename="'.$fichier->filename.'"',
            'Cache-Control' => 'no-store, private',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }
}
