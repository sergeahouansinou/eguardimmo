<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Models;

use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Fiche publique d'une agence sur SeBook : le contenu vient de l'organisation et de son identité légale, la fiche ne porte que la référence opaque et les choix de visibilité.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $public_ref
 * @property bool $listed
 * @property bool $show_phone
 * @property bool $show_email
 * @property Carbon|null $verified_at
 */
final class OrganizationPublicProfile extends Model
{
    use Auditable;
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id', 'public_ref', 'verified_at'];

    protected function casts(): array
    {
        return [
            'listed' => 'boolean',
            'show_phone' => 'boolean',
            'show_email' => 'boolean',
            'verified_at' => 'datetime',
        ];
    }
}
