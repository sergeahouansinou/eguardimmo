<?php

declare(strict_types=1);

namespace App\Modules\Planning\Support;

use App\Shared\Database\ContinuousCounter;
use App\Shared\Tenancy\CurrentOrganization;

/**
 * Numéro de service continu par organisation, pris dans la transaction de création : un échec n'en consomme aucun.
 */
final readonly class ServiceNumbers
{
    public function __construct(private ContinuousCounter $compteur, private CurrentOrganization $organisation) {}

    public function next(): int
    {
        return $this->compteur->next('planning_service_sequences', ['organization_id' => $this->organisation->id()]);
    }
}
