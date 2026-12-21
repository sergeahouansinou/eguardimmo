<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Http\Resources\LeadResource;
use App\Modules\Listings\Queries\OrganizationLeads;

final class ShowLeadController
{
    public function __invoke(string $lead, OrganizationLeads $demandes): LeadResource
    {
        return new LeadResource($demandes->view($demandes->get($lead)));
    }
}
