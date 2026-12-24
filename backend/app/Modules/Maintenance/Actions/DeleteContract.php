<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\ContractStatus;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Support\ContractLocks;
use Illuminate\Support\Facades\DB;

final readonly class DeleteContract
{
    public function __construct(private ContractLocks $verrous) {}

    /**
     * Suppression douce, brouillon seulement : un contrat qui a été actif reste dans l'historique du fournisseur.
     */
    public function handle(string $id): void
    {
        DB::transaction(function () use ($id): void {
            $contrat = $this->verrous->contract($id);

            if ($contrat->status !== ContractStatus::Draft) {
                throw ErrorCode::ContractStatusInvalid->problem();
            }

            $contrat->delete();
        });
    }
}
