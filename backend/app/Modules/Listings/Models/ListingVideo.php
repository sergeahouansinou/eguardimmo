<?php

declare(strict_types=1);

namespace App\Modules\Listings\Models;

use App\Modules\Listings\Database\Factories\ListingVideoFactory;
use App\Modules\Listings\Enums\VideoStatus;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $public_ref
 * @property string $organization_id
 * @property string $listing_id
 * @property string $uploaded_by
 * @property string|null $caption
 * @property string $path
 * @property string|null $poster_path
 * @property string $mime_type
 * @property int $size_bytes
 * @property int $duration_seconds
 * @property VideoStatus $status
 * @property Carbon|null $removed_at
 * @property Carbon $created_at
 */
#[UseFactory(ListingVideoFactory::class)]
final class ListingVideo extends Model
{
    use BelongsToOrganization;

    /** @use HasFactory<ListingVideoFactory> */
    use HasFactory;

    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id', 'public_ref'];

    protected function casts(): array
    {
        return [
            'status' => VideoStatus::class,
            'size_bytes' => 'integer',
            'duration_seconds' => 'integer',
            'removed_at' => 'datetime',
        ];
    }
}
