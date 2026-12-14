<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use Money\Money;

final readonly class SubAccountPageData
{
    /**
     * @param  list<SubAccountData>  $accounts
     * @param  Money  $balance  solde de tous les sous-comptes retenus, sens normal du compte
     */
    public function __construct(
        public array $accounts,
        public int $total,
        public Money $balance,
        public int $page,
        public int $perPage,
    ) {}
}
