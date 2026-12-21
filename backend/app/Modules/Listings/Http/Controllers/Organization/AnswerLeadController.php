<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Actions\AnswerLead;
use App\Modules\Listings\Http\Requests\AnswerLeadRequest;
use App\Modules\Listings\Http\Resources\LeadResource;
use App\Modules\Listings\Queries\OrganizationLeads;

final class AnswerLeadController
{
    public function __invoke(string $lead, AnswerLeadRequest $request, OrganizationLeads $demandes, AnswerLead $repondre): LeadResource
    {
        return new LeadResource($demandes->view($repondre->handle($demandes->get($lead), $request->eventId())));
    }
}
