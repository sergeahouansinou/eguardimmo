<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support\Own;

use App\Shared\Database\ContinuousCounter;
use App\Shared\Tenancy\CurrentOrganization;

/**
 * Le numéro s'imprime dans le PDF avant que Documents ne numérote la pièce : les deux séquences (par organisation, type
 * `attestation`) avancent ensemble, dans la même transaction, et l'émission vérifie qu'elles coïncident.
 */
final readonly class AttestationNumbers
{
    public function __construct(private ContinuousCounter $compteur, private CurrentOrganization $organisation) {}

    public function next(): string
    {
        return sprintf('ATT-%06d', $this->compteur->next('lease_attestation_sequences', ['organization_id' => $this->organisation->id()]));
    }
}
