<?php

declare(strict_types=1);

namespace App\Modules\Listings\Models;

use App\Modules\Listings\Database\Factories\ListingReviewFactory;
use App\Modules\Listings\Enums\ReviewStatus;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Donnée du voyageur, sans organisation : la clé est le couple (compte, annonce).
 *
 * @property string $id
 * @property string $listing_id
 * @property string $user_id
 * @property int $rating
 * @property string|null $comment
 * @property ReviewStatus $status
 * @property bool $verified_stay
 * @property Carbon $created_at
 */
#[UseFactory(ListingReviewFactory::class)]
final class ListingReview extends Model
{
    /** @use HasFactory<ListingReviewFactory> */
    use HasFactory;

    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return [
            'rating' => 'integer',
            'status' => ReviewStatus::class,
            'verified_stay' => 'boolean',
        ];
    }
}
