<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Organizations\PublicApi\MembershipDirectory;

final readonly class OrganizationMembers
{
    public function __construct(private MembershipDirectory $adhesions) {}

    public function includes(string $userId, string $organizationId): bool
    {
        foreach ($this->adhesions->membershipsOf($userId) as $adhesion) {
            if ($adhesion->organizationId === $organizationId) {
                return true;
            }
        }

        return false;
    }
}
