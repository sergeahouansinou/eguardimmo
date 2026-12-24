<?php

declare(strict_types=1);

namespace App\Modules\Organizations\PublicApi;

use App\Modules\Organizations\Data\PublicAgencyData;
use App\Modules\Organizations\Queries\PublicAgencies;

/**
 * Fiches publiques d'agences pour SeBook. Une agence apparaît seulement si elle a activé sa fiche, n'est pas suspendue et a renseigné son identité légale ; téléphone et e-mail ne sortent que si l'agence les a rendus publics.
 */
final readonly class AgencyDirectory
{
    public function __construct(private PublicAgencies $agences) {}

    /**
     * @param  list<string>  $organizationIds
     * @return array<string, string> référence par identifiant d'organisation ; les organisations sans fiche publique sont absentes
     */
    public function refs(array $organizationIds): array
    {
        return $this->agences->refs($organizationIds);
    }

    /**
     * @param  list<string>  $organizationIds
     * @param  string|null  $name  texte contenu dans le nom commercial, sans accents ni casse
     * @return list<PublicAgencyData> triées par nom puis référence
     */
    public function among(array $organizationIds, ?string $name = null): array
    {
        return $this->agences->among($organizationIds, $name);
    }

    public function find(string $ref): ?PublicAgencyData
    {
        return $this->agences->find($ref);
    }
}
