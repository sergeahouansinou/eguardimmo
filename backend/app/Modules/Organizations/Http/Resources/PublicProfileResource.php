<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Resources;

use App\Modules\Organizations\Models\OrganizationPublicProfile;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property OrganizationPublicProfile $resource
 */
final class PublicProfileResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $p = $this->resource;

        return [
            'ref' => $p->public_ref,
            'listed' => $p->listed,
            'show_phone' => $p->show_phone,
            'show_email' => $p->show_email,
            'verified' => $p->verified_at !== null,
        ];
    }
}
