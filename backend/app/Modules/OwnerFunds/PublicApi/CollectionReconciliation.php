<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\PublicApi;

use App\Modules\Banking\PublicApi\BankReconciliationStatus;

/**
 * Pointage des encaissements, pour les lectures composées : seul OwnerFunds lit Banking (ADR 0005). N'écrit rien.
 */
final readonly class CollectionReconciliation
{
    public function __construct(private BankReconciliationStatus $banque) {}

    /**
     * @param  list<string>  $entryIds
     * @return array<string, bool> vrai quand l'écriture est pointée ; une écriture absente d'un compte suivi n'est pas rapprochable
     */
    public function entryStates(array $entryIds): array
    {
        return $this->banque->entryStates($entryIds);
    }
}
