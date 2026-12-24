<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

use App\Modules\Organizations\Data\TeamMemberData;

/**
 * Un membre désigné par son compte ; sans nom, c'est un ancien membre (`active` faux).
 */
final readonly class PersonData
{
    public function __construct(
        public string $userId,
        public ?string $name,
        public bool $active,
    ) {}

    /**
     * @param  array<string, TeamMemberData>  $membres  membres actifs par identifiant de compte
     */
    public static function of(string $userId, array $membres): self
    {
        $membre = $membres[$userId] ?? null;
        $nom = $membre === null ? '' : trim("{$membre->firstName} {$membre->lastName}");

        return new self($userId, $nom === '' ? null : $nom, $membre !== null);
    }
}
