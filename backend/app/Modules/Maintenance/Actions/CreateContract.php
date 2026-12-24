<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Data\ContractInputData;
use App\Modules\Maintenance\Enums\ContractStatus;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Enums\SupplierStatus;
use App\Modules\Maintenance\Models\SupplierContract;
use App\Modules\Maintenance\Models\SupplierProfile;
use App\Modules\Maintenance\Support\ContractLocks;
use App\Modules\Maintenance\Support\ContractReferences;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

final readonly class CreateContract
{
    public function __construct(
        private PartyDirectory $parties,
        private UnitDirectory $biens,
        private OrganizationDirectory $organisation,
        private ContractReferences $references,
        private ContractLocks $verrous,
    ) {}

    /**
     * Crée le contrat en brouillon. Statut, référence, organisation et devise ne viennent jamais du client ; la devise est celle de
     * l'organisation. Un fournisseur archivé ou anonymisé ne reçoit pas de nouveau contrat.
     */
    public function handle(string $supplierProfileId, ContractInputData $donnees, ?string $renewsContractId): SupplierContract
    {
        return DB::transaction(function () use ($supplierProfileId, $donnees, $renewsContractId): SupplierContract {
            $profil = (Str::isUuid($supplierProfileId) ? SupplierProfile::query()->whereKey($supplierProfileId)->lockForUpdate()->first() : null) ?? throw ErrorCode::SupplierNotFound->problem();

            if ($profil->status === SupplierStatus::Archived || $this->parties->find($profil->party_id)->isAnonymized) {
                throw ErrorCode::SupplierUnavailable->problem();
            }

            if ($donnees->propertyId !== null) {
                $this->biens->findProperty($donnees->propertyId);
            }

            if ($renewsContractId !== null) {
                $precedent = $this->verrous->contract($renewsContractId);

                if ($precedent->supplier_profile_id !== $profil->id || ! in_array($precedent->status, [ContractStatus::Active, ContractStatus::Expired], true)) {
                    throw ErrorCode::ContractStatusInvalid->problem('Ce contrat ne peut pas être renouvelé.');
                }
            }

            return SupplierContract::query()->create([
                'supplier_profile_id' => $profil->id,
                'property_id' => $donnees->propertyId,
                'reference' => $this->references->next($donnees->startsOn),
                'title' => $donnees->title,
                'description' => $donnees->description,
                'status' => ContractStatus::Draft,
                'frequency' => $donnees->frequency,
                'amount_minor' => $donnees->amountMinor,
                'currency' => $this->organisation->currency()->getCode(),
                'starts_on' => $donnees->startsOn->toDateString(),
                'ends_on' => $donnees->endsOn?->toDateString(),
                'auto_renew' => $donnees->autoRenew,
                'renewal_notice_days' => $donnees->autoRenew ? $donnees->renewalNoticeDays : null,
                'contact_name' => $donnees->contactName,
                'renews_contract_id' => $renewsContractId,
                'created_by_user_id' => is_string(auth()->id()) ? auth()->id() : null,
                'lock_version' => 1,
            ]);
        });
    }
}
