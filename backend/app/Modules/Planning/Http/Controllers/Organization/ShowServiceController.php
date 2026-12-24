<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Http\Resources\ServiceResource;
use App\Modules\Planning\Queries\Services;

final class ShowServiceController
{
    public function __invoke(string $service, Services $services): ServiceResource
    {
        return new ServiceResource($services->view($services->get($service)));
    }
}
