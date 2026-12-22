<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Support;

use App\Shared\Database\ContinuousCounter;
use App\Shared\Tenancy\CurrentOrganization;

final readonly class EquipmentReferences
{
    public function __construct(
        private ContinuousCounter $compteur,
        private CurrentOrganization $contexte,
    ) {}

    /**
     * À appeler dans la transaction qui crée l'équipement : son annulation libère le numéro.
     */
    public function equipment(): string
    {
        return sprintf('EQP-%04d', $this->compteur->next('equipment_sequences', ['organization_id' => $this->contexte->id()]));
    }

    /**
     * À appeler dans la transaction qui crée le plan : son annulation libère le numéro.
     */
    public function plan(): string
    {
        return sprintf('PLN-%04d', $this->compteur->next('maintenance_plan_sequences', ['organization_id' => $this->contexte->id()]));
    }
}
