<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\ContractStatus;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\SupplierContract;
use App\Modules\Maintenance\Support\ContractLocks;
use Illuminate\Support\Facades\DB;

final readonly class ActivateContract
{
    public function __construct(private ContractLocks $verrous) {}

    /**
     * Brouillon vers actif. Un contrat qui en renouvelle un autre le fait passer « renouvelé » dans la même transaction, s'il est
     * encore actif ou expiré ; un précédent résilié entre-temps reste tel quel.
     */
    public function handle(string $id): SupplierContract
    {
        return DB::transaction(function () use ($id): SupplierContract {
            $contrat = $this->verrous->contract($id);

            if ($contrat->status !== ContractStatus::Draft) {
                throw ErrorCode::ContractStatusInvalid->problem();
            }

            $contrat->forceFill(['status' => ContractStatus::Active, 'lock_version' => $contrat->lock_version + 1])->save();

            if ($contrat->renews_contract_id !== null) {
                $precedent = $this->verrous->contract($contrat->renews_contract_id);

                if ($precedent->supplier_profile_id === $contrat->supplier_profile_id && in_array($precedent->status, [ContractStatus::Active, ContractStatus::Expired], true)) {
                    $precedent->forceFill(['status' => ContractStatus::Renewed, 'lock_version' => $precedent->lock_version + 1])->save();
                }
            }

            return $contrat;
        });
    }
}
