<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\ListAttestationsRequest;
use App\Modules\Reporting\Http\Resources\LeaseAttestationResource;
use App\Modules\Reporting\Models\LeaseAttestation;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListAttestationsController
{
    public function __invoke(ListAttestationsRequest $request, ?string $lease = null): AnonymousResourceCollection
    {
        $requete = LeaseAttestation::query()->orderByDesc('issued_at')->orderByDesc('id');
        $bail = $lease ?? ($request->filled('lease') ? $request->string('lease')->toString() : null);

        if ($bail !== null) {
            $requete->where('lease_id', $bail);
        }

        if ($request->filled('type')) {
            $requete->where('type', $request->string('type')->toString());
        }

        return LeaseAttestationResource::collection($requete->cursorPaginate($request->perPage()));
    }
}
