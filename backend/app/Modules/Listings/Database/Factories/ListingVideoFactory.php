<?php

declare(strict_types=1);

namespace App\Modules\Listings\Database\Factories;

use App\Modules\Listings\Enums\VideoStatus;
use App\Modules\Listings\Models\ListingVideo;
use App\Modules\Listings\Support\PublicRef;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

/**
 * @extends Factory<ListingVideo>
 */
final class ListingVideoFactory extends Factory
{
    protected $model = ListingVideo::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'public_ref' => PublicRef::generate(),
            'listing_id' => (string) fake()->uuid(),
            'uploaded_by' => (string) fake()->uuid(),
            'caption' => 'Visite de la villa et de son jardin.',
            'path' => (string) Str::uuid7(),
            'poster_path' => null,
            'mime_type' => 'video/mp4',
            'size_bytes' => 1024,
            'duration_seconds' => 30,
            'status' => VideoStatus::Published,
        ];
    }
}
