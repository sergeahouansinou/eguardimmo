<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\PublicApi\MembershipDirectory;

/**
 * Qui gère les vidéos d'une organisation : les rôles qui déposent des annonces, comme sur l'espace agence.
 */
final readonly class VideoOwnership
{
    private const array ROLES = [MemberRole::Owner, MemberRole::Admin, MemberRole::Manager];

    public function __construct(private MembershipDirectory $adhesions) {}

    /**
     * @return list<string>
     */
    public function organizationsOf(string $userId): array
    {
        $ids = [];

        foreach ($this->adhesions->membershipsOf($userId) as $adhesion) {
            if (in_array($adhesion->role, self::ROLES, true)) {
                $ids[] = $adhesion->organizationId;
            }
        }

        return $ids;
    }

    public function manages(string $userId, string $organizationId): bool
    {
        return in_array($organizationId, $this->organizationsOf($userId), true);
    }

    public function accessBlock(string $organizationId, bool $hasConfirmedTwoFactor): ?string
    {
        return $this->adhesions->accessBlock($organizationId, $hasConfirmedTwoFactor);
    }
}
