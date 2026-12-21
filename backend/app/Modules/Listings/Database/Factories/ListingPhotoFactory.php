<?php

declare(strict_types=1);

namespace App\Modules\Listings\Database\Factories;

use App\Modules\Listings\Models\ListingPhoto;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

/**
 * @extends Factory<ListingPhoto>
 */
final class ListingPhotoFactory extends Factory
{
    protected $model = ListingPhoto::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'listing_id' => (string) fake()->uuid(),
            'path' => (string) Str::uuid7(),
            'position' => 1,
        ];
    }
}
