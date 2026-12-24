<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Support;

use App\Shared\Database\ContinuousCounter;
use App\Shared\Tenancy\CurrentOrganization;

/**
 * À appeler dans la transaction qui crée l'état : son annulation libère le numéro.
 */
final readonly class InspectionReferences
{
    public function __construct(private ContinuousCounter $compteur, private CurrentOrganization $organisation) {}

    public function next(): string
    {
        return sprintf('INS-%06d', $this->compteur->next('inspection_sequences', ['organization_id' => $this->organisation->id()]));
    }
}
