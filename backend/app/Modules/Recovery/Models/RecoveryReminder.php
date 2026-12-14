<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Models;

use App\Shared\Money\MoneyCast;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;
use Money\Money;

/**
 * Relance envoyée à un locataire pour un bail ; une par jour au plus, jamais modifiée.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $batch_id
 * @property string $lease_id
 * @property string $party_id
 * @property Carbon $reminded_on
 * @property Carbon $due_date
 * @property string $currency
 * @property Money $amount_due
 * @property string|null $act_id
 * @property string $sent_by_user_id
 */
final class RecoveryReminder extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    protected $table = 'recovery_reminders';

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $fillable = ['batch_id', 'lease_id', 'party_id', 'reminded_on', 'due_date', 'currency', 'amount_due', 'act_id', 'sent_by_user_id'];

    protected function casts(): array
    {
        return ['reminded_on' => 'date:Y-m-d', 'due_date' => 'date:Y-m-d', 'amount_due' => MoneyCast::class.':currency'];
    }
}
