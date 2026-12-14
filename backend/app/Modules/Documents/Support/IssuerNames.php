<?php

declare(strict_types=1);

namespace App\Modules\Documents\Support;

use App\Modules\Parties\PublicApi\PartyDirectory;

/**
 * Noms des émetteurs de pièces, chargés par lot et mémorisés le temps de la requête.
 */
final class IssuerNames
{
    /** @var array<string, string|null> */
    private array $noms = [];

    public function __construct(private readonly PartyDirectory $parties) {}

    /**
     * @param  list<string>  $ids
     */
    public function prime(array $ids): void
    {
        $manquants = array_values(array_unique(array_diff($ids, array_keys($this->noms))));

        if ($manquants === []) {
            return;
        }

        $cartes = $this->parties->contactCards($manquants);

        foreach ($manquants as $id) {
            $this->noms[$id] = isset($cartes[$id]) ? $cartes[$id]->displayName : null;
        }
    }

    public function of(string $id): ?string
    {
        $this->prime([$id]);

        return $this->noms[$id];
    }
}
