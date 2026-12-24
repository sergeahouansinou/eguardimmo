<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Controllers\Organization;

use App\Modules\Leases\Http\Resources\SignatureRequestResource;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Modules\Leases\Queries\Leases;
use App\Modules\Leases\Queries\SignatureRequests;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class ListSignatureRequestsController
{
    public function __invoke(string $lease, Request $request, Leases $leases, SignatureRequests $demandes): JsonResponse
    {
        $bail = $leases->get($lease);

        return new JsonResponse(['data' => array_map(
            fn (LeaseSignatureRequest $d): array => (new SignatureRequestResource($d, $d->lease_lock_version !== $bail->lock_version))->toArray($request),
            $demandes->ofLease($bail->id),
        )]);
    }
}
