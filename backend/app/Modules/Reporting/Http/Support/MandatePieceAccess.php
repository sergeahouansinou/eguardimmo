<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Support;

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\PublicApi\MembershipDirectory;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Http\Request;

final readonly class MandatePieceAccess
{
    public function __construct(
        private MembershipDirectory $adhesions,
        private CurrentOrganization $organisation,
    ) {}

    public function visibleTo(Request $request): bool
    {
        $role = $this->adhesions->activeMembership((string) $request->user()?->getAuthIdentifier(), $this->organisation->id())?->role;

        return in_array($role, [MemberRole::Owner, MemberRole::Admin, MemberRole::Manager], true);
    }
}
