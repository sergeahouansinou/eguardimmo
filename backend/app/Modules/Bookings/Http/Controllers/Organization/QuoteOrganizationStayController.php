<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Http\Controllers\Organization;

use App\Modules\Bookings\Actions\QuoteAgencyStay;
use App\Modules\Bookings\Http\Requests\QuoteAgencyStayRequest;
use App\Modules\Bookings\Http\Resources\OrganizationQuoteResource;

final class QuoteOrganizationStayController
{
    public function __invoke(QuoteAgencyStayRequest $request, QuoteAgencyStay $devis): OrganizationQuoteResource
    {
        return new OrganizationQuoteResource($devis->handle($request->toData(), $request->nightlyMinor()));
    }
}
