<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\ContractStatus;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\SupplierContract;
use App\Modules\Maintenance\Support\ContractLocks;
use Illuminate\Support\Facades\DB;

final readonly class TerminateContract
{
    public function __construct(private ContractLocks $verrous) {}

    public function handle(string $id): SupplierContract
    {
        return DB::transaction(function () use ($id): SupplierContract {
            $contrat = $this->verrous->contract($id);

            if ($contrat->status !== ContractStatus::Active) {
                throw ErrorCode::ContractStatusInvalid->problem();
            }

            $contrat->forceFill(['status' => ContractStatus::Terminated, 'terminated_at' => now(), 'lock_version' => $contrat->lock_version + 1])->save();

            return $contrat;
        });
    }
}
