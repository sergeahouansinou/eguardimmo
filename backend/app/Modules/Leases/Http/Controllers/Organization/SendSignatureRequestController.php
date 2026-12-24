<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Actions\RequestLeaseSignature;
use App\Modules\Leases\Http\Requests\SendSignatureRequestRequest;
use App\Modules\Leases\Http\Resources\SignatureRequestResource;
use App\Modules\Leases\Queries\Leases;
use App\Modules\Leases\Support\ProofContexts;
use Illuminate\Http\JsonResponse;

final class SendSignatureRequestController
{
    public function __invoke(string $lease, SendSignatureRequestRequest $request, Leases $leases, RequestLeaseSignature $action, ProofContexts $contextes): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $demande = $action->handle($leases->get($lease), $user, (string) $request->validated('party_id'), $contextes->of($request));

        return (new SignatureRequestResource($demande))->response()->setStatusCode(201);
    }
}
