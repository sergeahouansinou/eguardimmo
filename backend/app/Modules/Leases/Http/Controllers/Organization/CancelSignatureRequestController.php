<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Actions\CancelSignatureRequest;
use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Http\Resources\SignatureRequestResource;
use App\Modules\Leases\Queries\Leases;
use App\Modules\Leases\Queries\SignatureRequests;
use App\Modules\Leases\Support\ProofContexts;
use Illuminate\Http\Request;

final class CancelSignatureRequestController
{
    public function __invoke(string $lease, string $signature, Request $request, Leases $leases, SignatureRequests $demandes, CancelSignatureRequest $action, ProofContexts $contextes): SignatureRequestResource
    {
        /** @var User $user */
        $user = $request->user();
        $bail = $leases->get($lease);
        $demande = $demandes->findOfLease($bail->id, $signature) ?? throw ErrorCode::SignatureRequestNotFound->problem();

        return new SignatureRequestResource($action->handle($demande, $user, $contextes->of($request)));
    }
}
