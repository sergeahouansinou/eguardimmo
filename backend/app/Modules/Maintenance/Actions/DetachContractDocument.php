<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Support\ContractLocks;
use Illuminate\Support\Facades\DB;

final readonly class DetachContractDocument
{
    public function __construct(private ContractLocks $verrous) {}

    public function handle(string $id): void
    {
        DB::transaction(function () use ($id): void {
            $contrat = $this->verrous->contract($id);

            if (! $contrat->status->isEditable()) {
                throw ErrorCode::ContractStatusInvalid->problem();
            }

            if ($contrat->stored_file_id === null) {
                throw ErrorCode::FileNotFound->problem();
            }

            $contrat->forceFill(['stored_file_id' => null, 'lock_version' => $contrat->lock_version + 1])->save();
        });
    }
}
