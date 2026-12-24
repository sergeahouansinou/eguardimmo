<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\DetachContractDocument;
use Illuminate\Http\Response;

final class DeleteContractDocumentController
{
    public function __invoke(string $contract, DetachContractDocument $action): Response
    {
        $action->handle($contract);

        return response()->noContent();
    }
}
