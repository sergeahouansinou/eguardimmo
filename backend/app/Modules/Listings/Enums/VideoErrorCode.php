<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

use App\Shared\Http\ApiProblem;

enum VideoErrorCode: string
{
    case VideoNotFound = 'video_not_found';
    case VideoForbidden = 'video_forbidden';
    case VideoInvalid = 'video_invalid';
    case VideoMetadataUnremovable = 'video_metadata_unremovable';
    case VideoTooLong = 'video_too_long';
    case VideoLimitReached = 'video_limit_reached';
    case VideoRangeNotSatisfiable = 'video_range_not_satisfiable';
    case CommentNotFound = 'video_comment_not_found';
    case ReportAlreadySubmitted = 'video_report_already_submitted';
    case ReportForbidden = 'video_report_forbidden';
    case TwoFactorRequired = 'video_two_factor_required';
    case OrganizationSuspended = 'video_organization_suspended';

    /**
     * @param  array<string, string>  $headers
     */
    public function problem(array $headers = []): ApiProblem
    {
        return new ApiProblem($this->value, $this->status(), $this->title(), $this->detail(), $headers);
    }

    public function status(): int
    {
        return match ($this) {
            self::VideoNotFound, self::CommentNotFound => 404,
            self::VideoForbidden, self::ReportForbidden, self::TwoFactorRequired, self::OrganizationSuspended => 403,
            self::VideoInvalid, self::VideoMetadataUnremovable, self::VideoTooLong, self::VideoLimitReached => 422,
            self::ReportAlreadySubmitted => 409,
            self::VideoRangeNotSatisfiable => 416,
        };
    }

    public function title(): string
    {
        return match ($this) {
            self::VideoNotFound => 'Vidéo introuvable',
            self::VideoForbidden => 'Action refusée',
            self::VideoInvalid, self::VideoMetadataUnremovable => 'Vidéo refusée',
            self::VideoTooLong => 'Vidéo trop longue',
            self::VideoLimitReached => 'Trop de vidéos',
            self::VideoRangeNotSatisfiable => 'Plage non satisfaisable',
            self::CommentNotFound => 'Commentaire introuvable',
            self::ReportAlreadySubmitted => 'Signalement déjà envoyé',
            self::ReportForbidden => 'Signalement impossible',
            self::TwoFactorRequired => 'Double authentification requise',
            self::OrganizationSuspended => 'Organisation suspendue',
        };
    }

    public function detail(): string
    {
        return match ($this) {
            self::VideoNotFound => 'Cette vidéo n\'existe pas ou n\'est pas disponible.',
            self::VideoForbidden => 'Cette vidéo n\'appartient pas à votre agence.',
            self::VideoInvalid => 'Ce fichier n\'est pas une vidéo MP4, WebM ou QuickTime exploitable.',
            self::VideoMetadataUnremovable => 'Les informations personnelles de cette vidéo (position, appareil) ne peuvent pas être effacées. Réenregistrez ou réexportez la vidéo puis réessayez.',
            self::VideoTooLong => 'Une vidéo dure deux minutes au plus.',
            self::VideoLimitReached => 'Une annonce porte trois vidéos au plus : supprimez-en une avant d\'en ajouter.',
            self::VideoRangeNotSatisfiable => 'La plage demandée dépasse la taille de la vidéo.',
            self::CommentNotFound => 'Ce commentaire n\'existe pas.',
            self::ReportAlreadySubmitted => 'Vous avez déjà signalé cette vidéo.',
            self::ReportForbidden => 'Vous ne pouvez pas signaler une vidéo de votre propre organisation.',
            self::TwoFactorRequired => 'Activez la double authentification sur votre compte pour gérer les vidéos de cette agence.',
            self::OrganizationSuspended => 'Cette agence est suspendue : ses vidéos ne peuvent plus être modifiées.',
        };
    }
}
