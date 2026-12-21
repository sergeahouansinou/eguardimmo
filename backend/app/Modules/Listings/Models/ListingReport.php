<?php

declare(strict_types=1);

namespace App\Modules\Listings\Models;

use App\Modules\Listings\Database\Factories\ListingReportFactory;
use App\Modules\Listings\Enums\ReportReason;
use App\Modules\Listings\Enums\ReportStatus;
use App\Modules\Listings\Enums\ReportTarget;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Donnée du voyageur, sans organisation : réservée à la modération de la plateforme, jamais renvoyée par une route publique.
 *
 * @property string $id
 * @property string $listing_id
 * @property string $user_id
 * @property ReportTarget $target
 * @property ReportReason $reason
 * @property string|null $details
 * @property ReportStatus $status
 * @property Carbon $created_at
 */
#[UseFactory(ListingReportFactory::class)]
final class ListingReport extends Model
{
    /** @use HasFactory<ListingReportFactory> */
    use HasFactory;

    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'target' => ReportTarget::class,
            'reason' => ReportReason::class,
            'status' => ReportStatus::class,
        ];
    }
}
