<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Resources;

use App\Modules\Maintenance\Enums\ContractStatus;
use App\Modules\Maintenance\Models\SupplierContract;
use App\Modules\Maintenance\Queries\ContractLookups;
use App\Modules\Maintenance\Support\Settings;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property SupplierContract $resource
 */
final class SupplierContractResource extends JsonResource
{
    public function __construct(SupplierContract $contrat, private readonly ContractLookups $lookups)
    {
        parent::__construct($contrat);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $c = $this->resource;
        $profil = $this->lookups->profiles[$c->supplier_profile_id] ?? null;
        $partie = $profil === null ? null : ($this->lookups->parties[$profil->party_id] ?? null);
        $fichier = $c->stored_file_id === null ? null : ($this->lookups->files[$c->stored_file_id] ?? null);
        $createur = $c->created_by_user_id === null ? null : ($this->lookups->creators[$c->created_by_user_id] ?? null);

        return [
            'id' => $c->id,
            'reference' => $c->reference,
            'title' => $c->title,
            'description' => $c->description,
            'status' => $c->status->value,
            'frequency' => $c->frequency->value,
            'amount_minor' => $c->amount_minor,
            'currency' => $c->currency,
            'starts_on' => $c->starts_on->toDateString(),
            'ends_on' => $c->ends_on?->toDateString(),
            'auto_renew' => $c->auto_renew,
            'renewal_notice_days' => $c->renewal_notice_days,
            'expires_soon' => $this->expiresSoon($c),
            'contact_name' => $c->contact_name,
            'supplier' => [
                'id' => $c->supplier_profile_id,
                'party_id' => $profil?->party_id,
                'name' => $partie?->displayName,
                'is_anonymized' => $partie !== null && $partie->isAnonymized,
                'status' => $profil?->status->value,
            ],
            'property' => $c->property_id === null ? null : ['id' => $c->property_id, 'name' => $this->lookups->properties[$c->property_id] ?? null],
            'document' => $fichier === null ? null : ['name' => $fichier->displayName, 'mime' => $fichier->mimeType, 'size_bytes' => $fichier->sizeBytes],
            'renews_contract_id' => $c->renews_contract_id,
            'created_by' => $c->created_by_user_id === null ? null : ['id' => $c->created_by_user_id, 'name' => $createur === '' ? null : $createur],
            'terminated_at' => $c->terminated_at?->toIso8601String(),
            'created_at' => $c->created_at?->toIso8601String(),
            'lock_version' => $c->lock_version,
        ];
    }

    private function expiresSoon(SupplierContract $contrat): bool
    {
        if ($contrat->status !== ContractStatus::Active || $contrat->ends_on === null) {
            return false;
        }

        $aujourdhui = CarbonImmutable::today();
        $fin = CarbonImmutable::parse($contrat->ends_on->toDateString());

        return $fin->greaterThanOrEqualTo($aujourdhui) && $fin->lessThanOrEqualTo($aujourdhui->addDays(Settings::contractExpiryWindowDays()));
    }
}
