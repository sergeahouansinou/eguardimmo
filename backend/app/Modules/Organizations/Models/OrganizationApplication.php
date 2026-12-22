<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Models;

use App\Modules\Organizations\Enums\ApplicationSector;
use App\Modules\Organizations\Enums\ApplicationStatus;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Enums\VatRegime;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

/**
 * Demande d'un compte pour obtenir un espace professionnel. La décision de l'équipe de la console n'est pas encore
 * branchée : une demande reste `pending` tant qu'elle n'est pas tranchée ; `issues` porte les points à corriger d'un refus.
 *
 * @property string $id
 * @property string $user_id
 * @property ApplicationStatus $status
 * @property OrganizationKind $kind
 * @property string $first_name
 * @property string $last_name
 * @property string $name
 * @property string $email
 * @property ApplicationSector $sector
 * @property string|null $sector_other
 * @property string $country
 * @property string $siren
 * @property string|null $siret
 * @property string $phone
 * @property string $address_line1
 * @property string $postal_code
 * @property string $city
 * @property string|null $professional_card_number
 * @property VatRegime $vat_regime
 * @property Carbon $submitted_at
 * @property Carbon|null $reviewed_at
 * @property list<array{title: string, detail: string}>|null $issues
 * @property string|null $organization_id
 * @property Carbon|null $trial_ends_at
 */
final class OrganizationApplication extends Model
{
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id'];

    /** @var array<string, mixed> */
    protected $attributes = [
        'status' => 'pending',
    ];

    /**
     * @return HasMany<OrganizationApplicationFile, $this>
     */
    public function files(): HasMany
    {
        return $this->hasMany(OrganizationApplicationFile::class, 'application_id');
    }

    protected function casts(): array
    {
        return [
            'status' => ApplicationStatus::class,
            'kind' => OrganizationKind::class,
            'sector' => ApplicationSector::class,
            'vat_regime' => VatRegime::class,
            'accepted_terms_at' => 'datetime',
            'submitted_at' => 'datetime',
            'reviewed_at' => 'datetime',
            'trial_ends_at' => 'datetime',
            'issues' => 'array',
        ];
    }
}
