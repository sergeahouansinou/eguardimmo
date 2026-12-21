<?php

declare(strict_types=1);

namespace App\Modules\Listings\Database\Factories;

use App\Modules\Listings\Enums\ReviewStatus;
use App\Modules\Listings\Models\ListingReview;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<ListingReview>
 */
final class ListingReviewFactory extends Factory
{
    protected $model = ListingReview::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'listing_id' => (string) fake()->uuid(),
            'user_id' => (string) fake()->uuid(),
            'rating' => 5,
            'comment' => 'Séjour très agréable.',
            'status' => ReviewStatus::Published,
            'verified_stay' => false,
        ];
    }

    public function pending(): self
    {
        return $this->state(fn (): array => ['status' => ReviewStatus::Pending]);
    }

    public function verified(): self
    {
        return $this->state(fn (): array => ['status' => ReviewStatus::Published, 'verified_stay' => true]);
    }
}
