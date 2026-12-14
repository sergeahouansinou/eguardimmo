<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Models\SavedView;

final class SavedViewRights
{
    public static function canManage(SavedView $vue, OrganizationMember $membre): bool
    {
        return $vue->user_id === $membre->user_id || ($vue->is_shared && $membre->role->managesTeam());
    }

    public static function ensureManageable(SavedView $vue, OrganizationMember $membre): void
    {
        if (! self::canManage($vue, $membre)) {
            throw ErrorCode::RoleForbidden->problem();
        }
    }
}
