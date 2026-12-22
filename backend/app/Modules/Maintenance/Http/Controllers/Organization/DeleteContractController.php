<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\DeleteContract;
use Illuminate\Http\Response;

final class DeleteContractController
{
    public function __invoke(string $contract, DeleteContract $action): Response
    {
        $action->handle($contract);

        return response()->noContent();
    }
}
