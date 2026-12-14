<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Data\SavedViewChangesData;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Models\SavedView;
use App\Modules\Organizations\Support\SavedViewRights;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

final class UpdateSavedView
{
    public function handle(SavedView $vue, OrganizationMember $auteur, SavedViewChangesData $changements): SavedView
    {
        SavedViewRights::ensureManageable($vue, $auteur);

        try {
            return DB::transaction(function () use ($vue, $changements): SavedView {
                $vue->name = $changements->name ?? $vue->name;
                $vue->filters = $changements->filters ?? $vue->filters;
                $vue->is_shared = $changements->isShared ?? $vue->is_shared;
                $vue->save();

                return $vue;
            });
        } catch (UniqueConstraintViolationException) {
            throw ErrorCode::SavedViewNameTaken->problem();
        }
    }
}
