<?php

declare(strict_types=1);

namespace App\Modules\Planning\Support;

use App\Modules\Organizations\Data\TeamMemberData;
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
        return array_map(fn (TeamMemberData $m): string => trim("{$m->firstName} {$m->lastName}"), $this->members());
    }

    /**
     * @return array<string, TeamMemberData> membres actifs par identifiant de compte
     */
    public function members(): array
    {
        $membres = [];

        foreach ($this->adhesions->activeTeam() as $membre) {
            $membres[$membre->userId] = $membre;
        }

        return $membres;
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
