<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\PublicApi\MembershipDirectory;
use App\Modules\Reporting\Http\Requests\ListContactRegisterRequest;
use App\Modules\Reporting\Queries\Registers\ContactRegister;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ListContactRegisterController
{
    public function __invoke(ListContactRegisterRequest $request, ContactRegister $registre, MembershipDirectory $adhesions, CurrentOrganization $contexte): JsonResponse
    {
        $role = $adhesions->activeMembership((string) $request->user()?->getAuthIdentifier(), $contexte->id())?->role;

        return response()->json($registre->of($request->filters(), CarbonImmutable::today(), $role !== null && $role !== MemberRole::Accountant));
    }
}
