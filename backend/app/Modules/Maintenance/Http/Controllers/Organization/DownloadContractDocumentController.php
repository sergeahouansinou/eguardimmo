<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Queries\SupplierContracts;
use Symfony\Component\HttpFoundation\StreamedResponse;

final class DownloadContractDocumentController
{
    public function __invoke(string $contract, SupplierContracts $contrats, DocumentStore $documents): StreamedResponse
    {
        $fichier = $contrats->get($contract)->stored_file_id ?? throw ErrorCode::FileNotFound->problem();

        return $documents->stream($fichier);
    }
}
