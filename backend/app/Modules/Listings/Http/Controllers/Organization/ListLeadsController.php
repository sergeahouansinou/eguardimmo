<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Http\Requests\ListLeadsRequest;
use App\Modules\Listings\Http\Resources\LeadResource;
use App\Modules\Listings\Queries\OrganizationLeads;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListLeadsController
{
    public function __invoke(ListLeadsRequest $request, OrganizationLeads $demandes): AnonymousResourceCollection
    {
        $page = $demandes->page($request->status(), $request->listingId(), $request->perPage(), $request->cursorValue());

        return LeadResource::collection($page->items)->additional(['meta' => ['has_more' => $page->hasMore, 'next_cursor' => $page->nextCursor]]);
    }
}
