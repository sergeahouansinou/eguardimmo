<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Models;

use App\Modules\Organizations\Enums\SettingsSection;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Réglages métier d'une organisation : une ligne par section. Le contenu est chiffré (IBAN de la section générale) ; le journal
 * d'audit ne reçoit que des noms de champs, jamais de valeurs.
 *
 * @property string $id
 * @property string $organization_id
 * @property SettingsSection $section
 * @property array<string, mixed> $payload
 * @property Carbon $updated_at
 */
final class OrganizationSetting extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    protected function casts(): array
    {
        return [
            'section' => SettingsSection::class,
            'payload' => 'encrypted:array',
        ];
    }
}
