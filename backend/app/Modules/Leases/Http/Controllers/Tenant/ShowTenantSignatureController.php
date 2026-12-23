<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Controllers\Tenant;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Http\Resources\Tenant\TenantSignatureRequestResource;
use App\Modules\Leases\Queries\TenantSignatureRequests;
use Illuminate\Http\Request;

final class ShowTenantSignatureController
{
    public function __invoke(string $signature, Request $request, TenantSignatureRequests $demandes): TenantSignatureRequestResource
    {
        /** @var User $user */
        $user = $request->user();
        $demande = $demandes->find($user->id, $signature) ?? throw ErrorCode::SignatureRequestNotFound->problem();

        return new TenantSignatureRequestResource($demande, $demandes->effectiveStatuses([$demande])[$demande->id]);
    }
}
