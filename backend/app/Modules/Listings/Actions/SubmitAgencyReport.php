<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Data\NewAgencyReportData;
use App\Modules\Listings\Data\ReportViewData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\ReportStatus;
use App\Modules\Listings\Enums\ReportTarget;
use App\Modules\Listings\Models\AgencyReport;
use App\Modules\Listings\Queries\OrganizationMembers;
use App\Modules\Listings\Queries\PublicAgencies;
use Carbon\CarbonImmutable;
use Illuminate\Database\UniqueConstraintViolationException;

final readonly class SubmitAgencyReport
{
    public function __construct(
        private PublicAgencies $agences,
        private OrganizationMembers $membres,
    ) {}

    /**
     * Un signalement par compte et par agence ; le statut est toujours `open`, seule la modération le fait évoluer.
     */
    public function handle(string $userId, string $ref, NewAgencyReportData $donnees): ReportViewData
    {
        $organisationId = $this->agences->resolve($ref)->organizationId;

        if ($this->membres->includes($userId, $organisationId)) {
            throw ErrorCode::ReportForbidden->problem();
        }

        if (AgencyReport::query()->where('agency_organization_id', $organisationId)->where('user_id', $userId)->exists()) {
            throw ErrorCode::ReportAlreadySubmitted->problem();
        }

        try {
            $signalement = AgencyReport::query()->create([
                'agency_organization_id' => $organisationId,
                'user_id' => $userId,
                'reason' => $donnees->reason,
                'details' => $donnees->details,
                'status' => ReportStatus::Open,
            ]);
        } catch (UniqueConstraintViolationException) {
            throw ErrorCode::ReportAlreadySubmitted->problem();
        }

        return new ReportViewData($signalement->id, ReportTarget::Agency, $donnees->reason, CarbonImmutable::instance($signalement->refresh()->created_at));
    }
}
