<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Models;

use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;

/**
 * Relance d'une sélection : la clé d'idempotence et son résultat, rejoué tel quel.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $author_user_id
 * @property string $idempotency_key
 * @property string $fingerprint
 * @property list<array{lease_id: string, party_id: string, status: string, reminded_on: string|null, case_id: string|null}> $results
 */
final class RecoveryReminderBatch extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    protected $table = 'recovery_reminder_batches';

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $fillable = ['author_user_id', 'idempotency_key', 'fingerprint', 'results'];

    protected function casts(): array
    {
        return ['results' => 'array'];
    }
}
