<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Data\NewVideoReportData;
use App\Modules\Listings\Data\VideoReportViewData;
use App\Modules\Listings\Enums\ReportStatus;
use App\Modules\Listings\Enums\VideoErrorCode;
use App\Modules\Listings\Models\VideoReport;
use App\Modules\Listings\Queries\PublicVideos;
use App\Modules\Listings\Queries\VideoOwnership;
use Carbon\CarbonImmutable;
use Illuminate\Database\UniqueConstraintViolationException;

final readonly class SubmitVideoReport
{
    public function __construct(
        private PublicVideos $videos,
        private VideoOwnership $gestion,
    ) {}

    /**
     * Un signalement par compte et par vidéo ; le statut est toujours `open`, seule la modération le fait évoluer.
     */
    public function handle(string $userId, string $ref, NewVideoReportData $donnees): VideoReportViewData
    {
        $video = $this->videos->published($ref);

        if ($this->gestion->manages($userId, $video->organization_id)) {
            throw VideoErrorCode::ReportForbidden->problem();
        }

        if (VideoReport::query()->where('video_id', $video->id)->where('user_id', $userId)->exists()) {
            throw VideoErrorCode::ReportAlreadySubmitted->problem();
        }

        try {
            $signalement = VideoReport::query()->create([
                'video_id' => $video->id,
                'user_id' => $userId,
                'reason' => $donnees->reason,
                'details' => $donnees->details,
                'status' => ReportStatus::Open,
            ]);
        } catch (UniqueConstraintViolationException) {
            throw VideoErrorCode::ReportAlreadySubmitted->problem();
        }

        return new VideoReportViewData($signalement->id, $donnees->reason, CarbonImmutable::instance($signalement->refresh()->created_at));
    }
}
