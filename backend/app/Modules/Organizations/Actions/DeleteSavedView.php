<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Models\SavedView;
use Illuminate\Support\Facades\DB;

final class DeleteSavedView
{
    public function handle(SavedView $vue): void
    {
        DB::transaction(fn (): ?bool => $vue->delete());
    }
}
