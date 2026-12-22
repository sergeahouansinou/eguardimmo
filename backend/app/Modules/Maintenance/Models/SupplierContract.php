<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Models;

use App\Modules\Maintenance\Enums\ContractFrequency;
use App\Modules\Maintenance\Enums\ContractStatus;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $organization_id
 * @property string $supplier_profile_id
 * @property string|null $property_id
 * @property string $reference
 * @property string $title
 * @property string|null $description
 * @property ContractStatus $status
 * @property ContractFrequency $frequency
 * @property int $amount_minor
 * @property string $currency
 * @property Carbon $starts_on
 * @property Carbon|null $ends_on
 * @property bool $auto_renew
 * @property int|null $renewal_notice_days
 * @property string|null $contact_name
 * @property string|null $stored_file_id
 * @property string|null $renews_contract_id
 * @property string|null $created_by_user_id
 * @property Carbon|null $terminated_at
 * @property int $lock_version
 * @property Carbon|null $created_at
 */
final class SupplierContract extends Model
{
    use Auditable;
    use BelongsToOrganization;
    use HasUuids;
    use SoftDeletes;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    /**
     * @return BelongsTo<SupplierProfile, $this>
     */
    public function supplier(): BelongsTo
    {
        return $this->belongsTo(SupplierProfile::class, 'supplier_profile_id');
    }

    /**
     * @return list<string>
     */
    public function auditMasked(): array
    {
        return ['description', 'contact_name'];
    }

    protected function casts(): array
    {
        return [
            'status' => ContractStatus::class,
            'frequency' => ContractFrequency::class,
            'amount_minor' => 'integer',
            'starts_on' => 'date',
            'ends_on' => 'date',
            'auto_renew' => 'boolean',
            'renewal_notice_days' => 'integer',
            'terminated_at' => 'datetime',
            'lock_version' => 'integer',
        ];
    }
}
