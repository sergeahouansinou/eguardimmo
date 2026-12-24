<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Controllers\Tenant;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Actions\RefuseLeaseSignature;
use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Http\Requests\RefuseTenantSignatureRequest;
use App\Modules\Leases\Http\Resources\Tenant\TenantSignatureRequestResource;
use App\Modules\Leases\Queries\TenantSignatureRequests;
use App\Modules\Leases\Support\ProofContexts;

final class RefuseTenantSignatureController
{
    public function __invoke(string $signature, RefuseTenantSignatureRequest $request, TenantSignatureRequests $demandes, RefuseLeaseSignature $action, ProofContexts $contextes): TenantSignatureRequestResource
    {
        /** @var User $user */
        $user = $request->user();
        $demande = $demandes->find($user->id, $signature) ?? throw ErrorCode::SignatureRequestNotFound->problem();

        $refusee = $action->handle($user, $demande, $request->reason(), $request->note(), $contextes->of($request));

        return new TenantSignatureRequestResource($refusee);
    }
}
