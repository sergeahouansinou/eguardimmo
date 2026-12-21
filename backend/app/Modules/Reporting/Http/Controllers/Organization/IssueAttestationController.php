<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Actions\IssueAttestation;
use App\Modules\Reporting\Http\Requests\IssueAttestationRequest;
use App\Modules\Reporting\Http\Resources\LeaseAttestationResource;
use App\Modules\Reporting\Support\IdempotencyHeader;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class IssueAttestationController
{
    public function __invoke(string $lease, IssueAttestationRequest $request, IssueAttestation $emission): JsonResponse
    {
        $cle = IdempotencyHeader::read($request);
        $aujourdhui = CarbonImmutable::today();
        $utilisateur = $request->user();
        [$attestation, $rejouee] = $emission->handle($request->toData($lease, $aujourdhui), $cle, $utilisateur === null ? null : (string) $utilisateur->getKey(), $aujourdhui);

        return (new LeaseAttestationResource($attestation))->response()->setStatusCode($rejouee ? 200 : 201);
    }
}
