<?php

declare(strict_types=1);

namespace App\Modules\Geography\PublicApi;

use App\Modules\Geography\Data\CityData;
use App\Modules\Geography\Data\ZoneData;
use App\Modules\Geography\Queries\Places;
use App\Modules\Geography\Support\FrenchDepartments;

/**
 * Lecture des communes pour les autres modules ; le référentiel est commun, sans contexte d'organisation.
 */
final readonly class CityDirectory
{
    public function __construct(private Places $lieux) {}

    public function find(string $id): ?CityData
    {
        return $this->lieux->many([$id])[$id] ?? null;
    }

    /**
     * Recherche par préfixe du nom ou du code postal, du plus proche au plus lointain dans l'ordre alphabétique.
     *
     * @return list<CityData>
     */
    public function search(string $terme, int $limite = Places::LIMITE): array
    {
        return $this->lieux->search($terme, max(1, $limite));
    }

    public function findBySlug(string $slug): ?CityData
    {
        return $this->lieux->bySlug($slug);
    }

    /**
     * Commune d'un pays par son nom, sans égard à la casse, aux accents ni aux tirets.
     */
    public function findByName(string $countryCode, string $name): ?CityData
    {
        return $this->lieux->named($countryCode, $name);
    }

    /**
     * Communes dont le centre est dans le rectangle (degrés décimaux) ; l'appelant borne la surface.
     *
     * @return list<string> identifiants
     */
    public function idsWithin(float $sud, float $ouest, float $nord, float $est): array
    {
        return $this->lieux->idsWithin($sud, $ouest, $nord, $est);
    }

    /**
     * Zone (département) d'une adresse : France seulement pour l'instant, null ailleurs ou si le code postal n'est pas reconnu.
     */
    public function zoneOf(string $countryCode, string $postalCode): ?ZoneData
    {
        if (strtoupper($countryCode) !== 'FR') {
            return null;
        }

        $nom = FrenchDepartments::nameOfPostalCode($postalCode);

        return $nom === null ? null : new ZoneData(str($nom)->slug()->toString(), $nom);
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, CityData> par identifiant ; les identifiants inconnus sont absents
     */
    public function findMany(array $ids): array
    {
        return $this->lieux->many($ids);
    }
}
