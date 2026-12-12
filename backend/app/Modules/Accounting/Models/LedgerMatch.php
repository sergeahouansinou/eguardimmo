<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Models;

use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * Lettrage : un groupe de lignes d'un même compte et d'une même partie dont les débits égalent les crédits. Ne touche jamais aux lignes du grand livre.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $account_id
 * @property string|null $party_id
 * @property string $currency
 * @property int $sequence
 */
final class LedgerMatch extends Model
{
    use Auditable;
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    public static function codeOf(int $sequence): string
    {
        $code = '';

        for ($reste = $sequence; $reste > 0; $reste = intdiv($reste - 1, 26)) {
            $code = chr(65 + ($reste - 1) % 26).$code;
        }

        return $code;
    }

    public function code(): string
    {
        return self::codeOf($this->sequence);
    }

    /**
     * @return HasMany<LedgerMatchLine, $this>
     */
    public function lines(): HasMany
    {
        return $this->hasMany(LedgerMatchLine::class);
    }
}
