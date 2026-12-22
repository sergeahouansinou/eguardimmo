<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Actions\DeleteService;
use App\Modules\Planning\Queries\Services;
use Illuminate\Http\Response;

final class DeleteServiceController
{
    public function __invoke(string $service, Services $services, DeleteService $supprimer): Response
    {
        $supprimer->handle($services->get($service));

        return response()->noContent();
    }
}
