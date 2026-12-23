<?php

declare(strict_types=1);

namespace App\Modules\Parties\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Masquage, par un compte, d'une invitation expirée : l'invitation elle-même n'est pas modifiée. Sans organisation, le
 * masquage appartient au compte.
 *
 * @property string $id
 * @property string $user_id
 * @property string $invitation_id
 * @property string $kind
 * @property Carbon $dismissed_at
 */
final class InvitationDismissal extends Model
{
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['dismissed_at' => 'datetime'];
    }
}
