<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Queries;

use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Enums\SavedViewScreen;
use App\Modules\Organizations\Models\SavedView;
use App\Shared\Tenancy\AcrossOrganizations;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Str;

final class SavedViews
{
    /**
     * @return Collection<int, SavedView>
     */
    public function visible(string $userId, SavedViewScreen $screen): Collection
    {
        return $this->visibleTo($userId)->where('screen', $screen->value)->orderBy('created_at')->orderBy('id')->get();
    }

    public function find(string $userId, string $id): SavedView
    {
        $vue = Str::isUuid($id) ? $this->visibleTo($userId)->whereKey($id)->first() : null;

        return $vue ?? throw ErrorCode::SavedViewNotFound->problem();
    }

    /**
     * @return Collection<int, SavedView>
     */
    public function privateViewsEverywhere(string $userId): Collection
    {
        return AcrossOrganizations::query(SavedView::class)->where('user_id', $userId)->where('is_shared', false)->get();
    }

    /**
     * @return Builder<SavedView>
     */
    private function visibleTo(string $userId): Builder
    {
        return SavedView::query()->where(fn (Builder $q) => $q->where('user_id', $userId)->orWhere('is_shared', true));
    }
}
