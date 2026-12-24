<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Support;

use App\Modules\Housekeeping\Enums\ErrorCode;
use App\Modules\Organizations\Data\TeamMemberData;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\PublicApi\MembershipDirectory;

/**
 * Membres actifs de l'organisation courante, hors comptable : seuls eux peuvent se voir confier un ménage.
 */
final readonly class Assignees
{
    public function __construct(private MembershipDirectory $adhesions) {}

    public function assertAssignable(string $userId): void
    {
        $ids = array_map(fn (TeamMemberData $m): string => $m->userId, $this->assignable());

        in_array($userId, $ids, true) || throw ErrorCode::AssigneeInvalid->problem();
    }

    /**
     * @return list<TeamMemberData>
     */
    public function assignable(): array
    {
        return array_values(array_filter($this->adhesions->activeTeam(), fn (TeamMemberData $m): bool => $m->role !== MemberRole::Accountant));
    }

    /**
     * @return array<string, string> noms des membres actifs par identifiant de compte ; le nom peut être vide
     */
    public function names(): array
    {
        $noms = [];

        foreach ($this->adhesions->activeTeam() as $membre) {
            $noms[$membre->userId] = trim("{$membre->firstName} {$membre->lastName}");
        }

        return $noms;
    }
}
