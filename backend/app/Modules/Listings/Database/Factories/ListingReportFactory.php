<?php

declare(strict_types=1);

namespace App\Modules\Listings\Database\Factories;

use App\Modules\Listings\Enums\ReportReason;
use App\Modules\Listings\Enums\ReportStatus;
use App\Modules\Listings\Enums\ReportTarget;
use App\Modules\Listings\Models\ListingReport;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<ListingReport>
 */
final class ListingReportFactory extends Factory
{
    protected $model = ListingReport::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'listing_id' => (string) fake()->uuid(),
            'user_id' => (string) fake()->uuid(),
            'target' => ReportTarget::Listing,
            'reason' => ReportReason::Misleading,
            'details' => null,
            'status' => ReportStatus::Open,
        ];
    }
}
