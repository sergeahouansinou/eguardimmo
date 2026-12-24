<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Resources;

use App\Modules\Organizations\Enums\ApplicationFileRole;
use App\Modules\Organizations\Enums\ApplicationStatus;
use App\Modules\Organizations\Models\OrganizationApplication;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin OrganizationApplication
 */
final class OrganizationApplicationResource extends JsonResource
{
    public static $wrap = 'data';

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $deposees = $this->files()->pluck('role')->map(fn (ApplicationFileRole $role): string => $role->value)->all();

        return [
            'id' => $this->id,
            'status' => $this->status->value,
            'kind' => $this->kind->value,
            'first_name' => $this->first_name,
            'last_name' => $this->last_name,
            'name' => $this->name,
            'email' => $this->email,
            'sector' => $this->sector->value,
            'sector_other' => $this->sector_other,
            'country' => $this->country,
            'siren' => $this->siren,
            'siret' => $this->siret,
            'phone' => $this->phone,
            'address' => [
                'line1' => $this->address_line1,
                'postal_code' => $this->postal_code,
                'city' => $this->city,
            ],
            'professional_card_number' => $this->professional_card_number,
            'vat_regime' => $this->vat_regime->value,
            'documents' => collect(ApplicationFileRole::cases())
                ->mapWithKeys(fn (ApplicationFileRole $role): array => [$role->value => in_array($role->value, $deposees, true)])
                ->all(),
            'issues' => $this->status === ApplicationStatus::Rejected ? ($this->issues ?? []) : [],
            'submitted_at' => $this->submitted_at->toIso8601String(),
            'reviewed_at' => $this->reviewed_at?->toIso8601String(),
            'organization_id' => $this->organization_id,
            'trial_ends_at' => $this->trial_ends_at?->toIso8601String(),
        ];
    }
}
