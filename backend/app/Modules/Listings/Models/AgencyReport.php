<?php

declare(strict_types=1);

namespace App\Modules\Listings\Models;

use App\Modules\Listings\Enums\ReportReason;
use App\Modules\Listings\Enums\ReportStatus;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Signalement d'une agence par un voyageur : donnée du voyageur, hors cloisonnement (l'agence signalée n'est jamais le contexte). Réservé à la modération de la plateforme, jamais renvoyé par une route publique.
 *
 * @property string $id
 * @property string $agency_organization_id
 * @property string $user_id
 * @property ReportReason $reason
 * @property string|null $details
 * @property ReportStatus $status
 * @property Carbon $created_at
 */
final class AgencyReport extends Model
{
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'reason' => ReportReason::class,
            'status' => ReportStatus::class,
        ];
    }
}
