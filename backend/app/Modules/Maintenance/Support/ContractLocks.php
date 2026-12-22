<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Support;

use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\SupplierContract;
use Illuminate\Support\Str;

final readonly class ContractLocks
{
    /**
     * À appeler dans une transaction : verrouille la ligne du contrat de l'organisation courante.
     */
    public function contract(string $id): SupplierContract
    {
        return (Str::isUuid($id) ? SupplierContract::query()->whereKey($id)->lockForUpdate()->first() : null) ?? throw ErrorCode::ContractNotFound->problem();
    }
}
