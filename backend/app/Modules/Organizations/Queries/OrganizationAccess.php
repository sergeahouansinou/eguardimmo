<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Queries;

use App\Modules\Organizations\Models\Organization;

final readonly class OrganizationAccess
{
    /**
     * « two_factor_required » si l'organisation impose la 2FA et que le compte n'en a pas de confirmée, « suspended » si elle est suspendue ou introuvable, null sinon.
     */
    public function block(string $organizationId, bool $hasConfirmedTwoFactor): ?string
    {
        $organisation = Organization::query()->find($organizationId);

        return match (true) {
            $organisation === null => 'suspended',
            $organisation->two_factor_required && ! $hasConfirmedTwoFactor => 'two_factor_required',
            $organisation->isSuspended() => 'suspended',
            default => null,
        };
    }
}
