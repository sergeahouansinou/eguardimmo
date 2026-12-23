<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Controllers\Tenant;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Http\Resources\Tenant\TenantSignatureSummaryResource;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Modules\Leases\Queries\TenantSignatureRequests;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class ListTenantSignaturesController
{
    public function __invoke(Request $request, TenantSignatureRequests $demandes): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $liste = $demandes->all($user->id);
        $statuts = $demandes->effectiveStatuses($liste);

        return new JsonResponse(['data' => array_map(function (LeaseSignatureRequest $demande) use ($statuts, $request): array {
            $ligne = (new TenantSignatureSummaryResource($demande))->toArray($request);
            $ligne['status'] = ($statuts[$demande->id] ?? SignatureRequestStatus::Superseded)->value;

            return $ligne;
        }, $liste)]);
    }
}
