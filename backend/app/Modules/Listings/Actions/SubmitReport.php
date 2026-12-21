<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Data\NewReportData;
use App\Modules\Listings\Data\ReportViewData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\ReportStatus;
use App\Modules\Listings\Models\ListingReport;
use App\Modules\Listings\Queries\OrganizationMembers;
use App\Modules\Listings\Queries\PublicListings;
use Carbon\CarbonImmutable;
use Illuminate\Database\UniqueConstraintViolationException;

final readonly class SubmitReport
{
    public function __construct(
        private PublicListings $annonces,
        private OrganizationMembers $membres,
    ) {}

    /**
     * Le statut est toujours `open` : seule la modération le fait évoluer.
     */
    public function handle(string $userId, string $ref, NewReportData $donnees): ReportViewData
    {
        $annonce = $this->annonces->published($ref);

        if ($this->membres->includes($userId, $annonce->organization_id)) {
            throw ErrorCode::ReportForbidden->problem();
        }

        if (ListingReport::query()->where('listing_id', $annonce->id)->where('user_id', $userId)->where('target', $donnees->target->value)->exists()) {
            throw ErrorCode::ReportAlreadySubmitted->problem();
        }

        try {
            $signalement = ListingReport::query()->create([
                'listing_id' => $annonce->id,
                'user_id' => $userId,
                'target' => $donnees->target,
                'reason' => $donnees->reason,
                'details' => $donnees->details,
                'status' => ReportStatus::Open,
            ]);
        } catch (UniqueConstraintViolationException) {
            throw ErrorCode::ReportAlreadySubmitted->problem();
        }

        return new ReportViewData($signalement->id, $donnees->target, $donnees->reason, CarbonImmutable::instance($signalement->refresh()->created_at));
    }
}
