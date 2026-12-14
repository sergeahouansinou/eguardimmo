<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Data\NewSavedViewData;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Models\SavedView;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

final class CreateSavedView
{
    public const int MAX_PER_SCREEN = 20;

    public function handle(OrganizationMember $auteur, NewSavedViewData $donnees): SavedView
    {
        try {
            return DB::transaction(function () use ($auteur, $donnees): SavedView {
                if (SavedView::query()->where('user_id', $auteur->user_id)->where('screen', $donnees->screen->value)->count() >= self::MAX_PER_SCREEN) {
                    throw ErrorCode::SavedViewLimitReached->problem();
                }

                return SavedView::query()->create([
                    'user_id' => $auteur->user_id,
                    'screen' => $donnees->screen,
                    'name' => $donnees->name,
                    'filters' => $donnees->filters,
                    'is_shared' => $donnees->isShared,
                ]);
            });
        } catch (UniqueConstraintViolationException) {
            throw ErrorCode::SavedViewNameTaken->problem();
        }
    }
}
