<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use Money\Money;

/**
 * Dette d'un locataire sur un bail.
 */
final readonly class DebtLineData
{
    /**
     * @param  list<Receivable>  $receivables  créances échues et non soldées
     * @param  Money  $outstanding  reste dû échu
     * @param  Money  $notDue  appelé mais pas encore échu
     * @param  string|null  $oldestDueDate  Y-m-d
     * @param  string|null  $caseId  dossier clos décrit par la ligne (onglet des dettes soldées)
     */
    public function __construct(
        public string $partyId,
        public string $leaseId,
        public array $receivables,
        public Money $outstanding,
        public Money $notDue,
        public ?string $oldestDueDate,
        public ?string $caseId = null,
    ) {}
}
