<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Actions\ChangeServiceStatus;
use App\Modules\Planning\Enums\ServiceStatus;
use App\Modules\Planning\Http\Resources\ServiceResource;
use App\Modules\Planning\Queries\Services;

final class PublishServiceController
{
    public function __invoke(string $service, Services $services, ChangeServiceStatus $changer): ServiceResource
    {
        return new ServiceResource($services->view($changer->handle($services->get($service), ServiceStatus::Published)));
    }
}
