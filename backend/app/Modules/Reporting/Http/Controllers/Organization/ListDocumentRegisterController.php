<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\PublicApi\MembershipDirectory;
use App\Modules\Reporting\Http\Requests\ListDocumentRegisterRequest;
use App\Modules\Reporting\Queries\Registers\DocumentRegister;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ListDocumentRegisterController
{
    public function __invoke(ListDocumentRegisterRequest $request, DocumentRegister $registre, MembershipDirectory $adhesions, CurrentOrganization $contexte): JsonResponse
    {
        $role = $adhesions->activeMembership((string) $request->user()?->getAuthIdentifier(), $contexte->id())?->role;

        $filtres = $request->filters();
        $partages = $role !== null && $role !== MemberRole::Accountant;

        if (! $partages && $filtres->sharing !== null) {
            throw ErrorCode::RoleForbidden->problem();
        }

        return response()->json($registre->of($filtres, CarbonImmutable::today(), $partages));
    }
}
