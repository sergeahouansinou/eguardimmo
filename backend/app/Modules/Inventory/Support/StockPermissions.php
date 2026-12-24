<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Support;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\PublicApi\MembershipDirectory;
use App\Shared\Tenancy\CurrentOrganization;

/**
 * Lecture pour tout membre actif, écriture pour owner, admin et manager : le même découpage que le middleware des routes.
 */
final readonly class StockPermissions
{
    public function __construct(
        private MembershipDirectory $adhesions,
        private CurrentOrganization $contexte,
    ) {}

    public function canRead(User $user): bool
    {
        return $this->role($user) !== null;
    }

    public function canWrite(User $user): bool
    {
        return in_array($this->role($user), [MemberRole::Owner, MemberRole::Admin, MemberRole::Manager], true);
    }

    private function role(User $user): ?MemberRole
    {
        return $this->adhesions->activeMembership($user->id, $this->contexte->id())?->role;
    }
}
