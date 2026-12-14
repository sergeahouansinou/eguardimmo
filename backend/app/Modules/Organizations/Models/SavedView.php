<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Models;

use App\Modules\Organizations\Enums\SavedViewScreen;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $organization_id
 * @property string $user_id
 * @property SavedViewScreen $screen
 * @property string $name
 * @property array<string, string|int|bool|list<string|int>|null> $filters
 * @property bool $is_shared
 * @property Carbon $created_at
 */
final class SavedView extends Model
{
    use Auditable;
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    /**
     * @return list<string>
     */
    public function auditMasked(): array
    {
        return ['name', 'filters'];
    }

    protected function casts(): array
    {
        return [
            'screen' => SavedViewScreen::class,
            'filters' => 'array',
            'is_shared' => 'boolean',
        ];
    }
}
