<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Support\OrganizationContext;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

final class ShowLogoController
{
    public function __invoke(Request $request, DocumentStore $documents): Response
    {
        $fichierId = OrganizationContext::organization($request)->logo_file_id;
        $fichier = $fichierId === null ? null : $documents->find($fichierId);

        if ($fichierId === null || $fichier === null) {
            throw ErrorCode::LogoNotFound->problem();
        }

        $contenu = $documents->contents($fichierId);

        return new Response($contenu, 200, [
            'Content-Type' => $fichier->mimeType,
            'Content-Length' => (string) strlen($contenu),
            'Content-Disposition' => 'inline',
            'X-Content-Type-Options' => 'nosniff',
            'Content-Security-Policy' => "default-src 'none'; sandbox",
            'Cache-Control' => 'private, max-age=3600',
        ]);
    }
}
