<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\AttachContractDocument;
use App\Modules\Maintenance\Http\Requests\UploadContractDocumentRequest;
use App\Modules\Maintenance\Http\Resources\SupplierContractResource;
use App\Modules\Maintenance\Queries\SupplierContracts;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\UploadedFile;

final class StoreContractDocumentController
{
    public function __invoke(string $contract, UploadContractDocumentRequest $request, AttachContractDocument $action, SupplierContracts $contrats): JsonResponse
    {
        /** @var UploadedFile $fichier */
        $fichier = $request->file('file');
        $contrat = $action->handle($contract, $fichier);

        return (new SupplierContractResource($contrat, $contrats->lookups([$contrat])))->response()->setStatusCode(201);
    }
}
