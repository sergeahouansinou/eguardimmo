<?php

declare(strict_types=1);

namespace App\Modules\Documents\Http\Controllers\Organization;

use App\Modules\Documents\Http\Requests\ShowCertificateSummaryRequest;
use App\Modules\Documents\Http\Resources\CertificateSummaryResource;
use App\Modules\Documents\Queries\Certificates;
use Carbon\CarbonImmutable;

final class ShowCertificateSummaryController
{
    public function __invoke(ShowCertificateSummaryRequest $request, Certificates $pieces): CertificateSummaryResource
    {
        return new CertificateSummaryResource($pieces->summary($request->subject(), CarbonImmutable::today()));
    }
}
