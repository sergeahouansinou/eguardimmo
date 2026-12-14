<?php

declare(strict_types=1);

namespace App\Modules\Banking\Http\Controllers\Organization;

use App\Modules\Banking\Http\Resources\BankingCountsResource;
use App\Modules\Banking\Queries\BankingOverview;

final class ShowCountsController
{
    public function __invoke(BankingOverview $apercu): BankingCountsResource
    {
        return new BankingCountsResource($apercu->counts());
    }
}
