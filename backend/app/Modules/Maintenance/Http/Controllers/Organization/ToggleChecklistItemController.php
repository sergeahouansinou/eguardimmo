<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\ToggleChecklistItem;
use App\Modules\Maintenance\Http\Requests\ToggleChecklistItemRequest;
use App\Modules\Maintenance\Http\Resources\ChecklistItemResource;

final class ToggleChecklistItemController
{
    public function __invoke(string $intervention, string $item, ToggleChecklistItemRequest $request, ToggleChecklistItem $action): ChecklistItemResource
    {
        return new ChecklistItemResource($action->handle($intervention, $item, $request->done()));
    }
}
