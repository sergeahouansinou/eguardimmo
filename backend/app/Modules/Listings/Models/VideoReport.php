<?php

declare(strict_types=1);

namespace App\Modules\Listings\Models;

use App\Modules\Listings\Enums\ReportStatus;
use App\Modules\Listings\Enums\VideoReportReason;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Donnée du voyageur, sans organisation : réservée à la modération de la plateforme, jamais renvoyée par une route publique.
 *
 * @property string $id
 * @property string $video_id
 * @property string $user_id
 * @property VideoReportReason $reason
 * @property string|null $details
 * @property ReportStatus $status
 * @property Carbon $created_at
 */
final class VideoReport extends Model
{
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'reason' => VideoReportReason::class,
            'status' => ReportStatus::class,
        ];
    }
}
