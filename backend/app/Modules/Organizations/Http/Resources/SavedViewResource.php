<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Resources;

use App\Modules\Organizations\Models\SavedView;
use App\Modules\Organizations\Support\OrganizationContext;
use App\Modules\Organizations\Support\SavedViewRights;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property SavedView $resource
 */
final class SavedViewResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->resource->id,
            'screen' => $this->resource->screen->value,
            'name' => $this->resource->name,
            'filters' => (object) $this->resource->filters,
            'is_shared' => $this->resource->is_shared,
            'can_edit' => SavedViewRights::canManage($this->resource, OrganizationContext::member($request)),
        ];
    }
}
