<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Data\ContractInputData;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\SupplierContract;
use App\Modules\Maintenance\Support\ContractLocks;
use App\Modules\Properties\PublicApi\UnitDirectory;
use Illuminate\Support\Facades\DB;

final readonly class UpdateContract
{
    public function __construct(
        private UnitDirectory $biens,
        private ContractLocks $verrous,
    ) {}

    /**
     * Le corps remplace tout ; le fournisseur, le statut, la référence et la devise ne changent pas. Brouillon ou actif seulement.
     */
    public function handle(string $id, ContractInputData $donnees, ?int $lockVersion): SupplierContract
    {
        return DB::transaction(function () use ($id, $donnees, $lockVersion): SupplierContract {
            $contrat = $this->verrous->contract($id);

            if (! $contrat->status->isEditable()) {
                throw ErrorCode::ContractStatusInvalid->problem();
            }

            if ($lockVersion !== null && $lockVersion !== $contrat->lock_version) {
                throw ErrorCode::ContractStale->problem();
            }

            if ($donnees->propertyId !== null && $donnees->propertyId !== $contrat->property_id) {
                $this->biens->findProperty($donnees->propertyId);
            }

            $contrat->forceFill([
                'property_id' => $donnees->propertyId,
                'title' => $donnees->title,
                'description' => $donnees->description,
                'frequency' => $donnees->frequency,
                'amount_minor' => $donnees->amountMinor,
                'starts_on' => $donnees->startsOn->toDateString(),
                'ends_on' => $donnees->endsOn?->toDateString(),
                'auto_renew' => $donnees->autoRenew,
                'renewal_notice_days' => $donnees->autoRenew ? $donnees->renewalNoticeDays : null,
                'contact_name' => $donnees->contactName,
                'lock_version' => $contrat->lock_version + 1,
            ])->save();

            return $contrat;
        });
    }
}
