<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Actions\CreateLead;
use App\Modules\Listings\Http\Requests\StoreLeadRequest;
use App\Modules\Listings\Http\Resources\LeadResource;
use App\Modules\Listings\Queries\OrganizationLeads;
use Illuminate\Http\JsonResponse;

final class StoreLeadController
{
    public function __invoke(StoreLeadRequest $request, CreateLead $creer, OrganizationLeads $demandes): JsonResponse
    {
        return (new LeadResource($demandes->view($creer->handle($request->toData()))))->response()->setStatusCode(201);
    }
}
