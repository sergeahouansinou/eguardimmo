<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Controllers\Organization;

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\PublicApi\MembershipDirectory;
use App\Modules\Recovery\Http\Requests\ShowDebtorAccountRequest;
use App\Modules\Recovery\Http\Resources\DebtorAccountResource;
use App\Modules\Recovery\Queries\DebtorAccount;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowDebtorAccountController
{
    public function __invoke(string $party, ShowDebtorAccountRequest $request, DebtorAccount $comptes, MembershipDirectory $adhesions, CurrentOrganization $organisation): JsonResponse
    {
        $today = CarbonImmutable::today();
        $role = $adhesions->activeMembership((string) $request->user()?->getAuthIdentifier(), $organisation->id())?->role;
        $compte = $comptes->of($party, $request->leaseId(), $today, $role !== null && $role !== MemberRole::Accountant);

        return (new DebtorAccountResource($compte, $today))->response()->header('Cache-Control', 'no-store, private');
    }
}
