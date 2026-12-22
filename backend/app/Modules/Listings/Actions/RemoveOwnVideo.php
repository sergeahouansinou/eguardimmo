<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Enums\VideoErrorCode;
use App\Modules\Listings\Queries\PublicVideos;
use App\Modules\Listings\Queries\VideoOwnership;

final readonly class RemoveOwnVideo
{
    public function __construct(
        private PublicVideos $videos,
        private VideoOwnership $gestion,
        private RemoveListingVideo $retirer,
    ) {}

    /**
     * Le membre d'une agence retire la vidéo de la sienne depuis le flux. Un autre compte reçoit 403 sur une vidéo visible de tous, 404 sinon : la route ne révèle rien de plus que le flux.
     */
    public function handle(string $userId, bool $hasConfirmedTwoFactor, string $ref): void
    {
        $video = $this->videos->owned($ref);

        if (! $this->gestion->manages($userId, $video->organization_id)) {
            throw ($this->videos->isVisible($video) ? VideoErrorCode::VideoForbidden : VideoErrorCode::VideoNotFound)->problem();
        }

        match ($this->gestion->accessBlock($video->organization_id, $hasConfirmedTwoFactor)) {
            'two_factor_required' => throw VideoErrorCode::TwoFactorRequired->problem(),
            'suspended' => throw VideoErrorCode::OrganizationSuspended->problem(),
            default => null,
        };

        $this->retirer->handle($video);
    }
}
