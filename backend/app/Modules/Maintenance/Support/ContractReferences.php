<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Support;

use App\Shared\Database\ContinuousCounter;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;

final readonly class ContractReferences
{
    public function __construct(
        private ContinuousCounter $compteur,
        private CurrentOrganization $contexte,
    ) {}

    /**
     * À appeler dans la transaction qui crée le contrat : son annulation libère le numéro.
     */
    public function next(CarbonImmutable $debut): string
    {
        $annee = (int) $debut->format('Y');
        $numero = $this->compteur->next('supplier_contract_sequences', ['organization_id' => $this->contexte->id(), 'year' => $annee]);

        return sprintf('CT-%d-%03d', $annee, $numero);
    }
}
