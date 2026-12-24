<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Actions\ReopenLead;
use App\Modules\Listings\Http\Resources\LeadResource;
use App\Modules\Listings\Queries\OrganizationLeads;

final class ReopenLeadController
{
    public function __invoke(string $lead, OrganizationLeads $demandes, ReopenLead $rouvrir): LeadResource
    {
        return new LeadResource($demandes->view($rouvrir->handle($demandes->get($lead))));
    }
}
