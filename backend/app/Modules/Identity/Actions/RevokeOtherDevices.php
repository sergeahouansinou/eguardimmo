<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Models\User;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class RevokeOtherDevices
{
    public function __construct(private RecordAudit $audit) {}

    /**
     * Jetons mobiles seulement, comme la liste des appareils : ni jeton console ni autre capacité.
     *
     * @return int nombre de jetons révoqués
     */
    public function handle(User $user, ?string $jetonCourant): int
    {
        return DB::transaction(function () use ($user, $jetonCourant): int {
            $revoques = $user->tokens()
                ->where('abilities', 'like', '%"'.IssueMobileToken::CAPACITE.'"%')
                ->when($jetonCourant !== null, fn ($requete) => $requete->whereKeyNot($jetonCourant))
                ->delete();

            $this->audit->handle('auth.token.revoked_others', $user->id, ['revoked' => $revoques, 'kept_token_id' => $jetonCourant]);

            return $revoques;
        });
    }
}
