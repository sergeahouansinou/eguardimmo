<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Controllers\Tenant;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Actions\SignLeaseAsTenant;
use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Http\Requests\SignTenantSignatureRequest;
use App\Modules\Leases\Http\Resources\Tenant\TenantSignatureRequestResource;
use App\Modules\Leases\Queries\TenantSignatureRequests;
use App\Modules\Leases\Support\ProofContexts;

final class SignTenantSignatureController
{
    public function __invoke(string $signature, SignTenantSignatureRequest $request, TenantSignatureRequests $demandes, SignLeaseAsTenant $action, ProofContexts $contextes): TenantSignatureRequestResource
    {
        /** @var User $user */
        $user = $request->user();
        $demande = $demandes->find($user->id, $signature) ?? throw ErrorCode::SignatureRequestNotFound->problem();

        $signee = $action->handle($user, $demande, (string) $request->validated('document_sha256'), $request->kind(), $contextes->of($request));

        return new TenantSignatureRequestResource($signee);
    }
}
