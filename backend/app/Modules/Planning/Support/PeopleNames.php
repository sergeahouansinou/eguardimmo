<?php

declare(strict_types=1);

namespace App\Modules\Planning\Support;

use App\Modules\Organizations\PublicApi\MembershipDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;

/**
 * Noms affichés des membres actifs et des fiches de contact. Un ancien membre ou une fiche inconnue n'a pas de nom.
 */
final readonly class PeopleNames
{
    public function __construct(
        private MembershipDirectory $adhesions,
        private PartyDirectory $parties,
    ) {}

    /**
     * @return array<string, string> membres actifs par identifiant de compte ; le nom peut être vide
     */
    public function team(): array
    {
        $noms = [];

        foreach ($this->adhesions->activeTeam() as $membre) {
            $noms[$membre->userId] = trim("{$membre->firstName} {$membre->lastName}");
        }

        return $noms;
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, string> par identifiant de fiche
     */
    public function parties(array $ids): array
    {
        return $ids === [] ? [] : array_map(fn ($fiche): string => $fiche->displayName, $this->parties->contactCards(array_values(array_unique($ids))));
    }
}
