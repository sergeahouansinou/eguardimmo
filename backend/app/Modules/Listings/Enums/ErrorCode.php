<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

use App\Shared\Http\ApiProblem;

enum ErrorCode: string
{
    case ListingNotFound = 'listing_not_found';
    case AgencyNotFound = 'agency_not_found';
    case ListingIncomplete = 'listing_incomplete';
    case ListingStaleVersion = 'listing_stale_version';
    case ListingArchived = 'listing_archived';
    case ListingCityInvalid = 'listing_city_invalid';
    case ListingUnitInvalid = 'listing_unit_invalid';
    case ListingUnitAlreadyListed = 'listing_unit_already_listed';
    case LeadNotFound = 'lead_not_found';
    case ReviewNotFound = 'review_not_found';
    case ReviewAlreadySubmitted = 'review_already_submitted';
    case ReviewForbidden = 'review_forbidden';
    case ReportAlreadySubmitted = 'report_already_submitted';
    case ReportForbidden = 'report_forbidden';
    case PhotoNotFound = 'photo_not_found';
    case PhotoLimitReached = 'photo_limit_reached';
    case PhotoInvalid = 'photo_invalid';
    case PhotoProcessingBusy = 'photo_processing_busy';

    public function problem(): ApiProblem
    {
        return new ApiProblem($this->value, $this->status(), $this->title(), $this->detail(), $this === self::PhotoProcessingBusy ? ['Retry-After' => '5'] : []);
    }

    public function status(): int
    {
        return match ($this) {
            self::ListingNotFound, self::AgencyNotFound, self::LeadNotFound, self::ReviewNotFound, self::PhotoNotFound => 404,
            self::ListingIncomplete, self::ListingCityInvalid, self::ListingUnitInvalid, self::ListingUnitAlreadyListed, self::PhotoLimitReached, self::PhotoInvalid => 422,
            self::ListingStaleVersion, self::ListingArchived, self::ReviewAlreadySubmitted, self::ReportAlreadySubmitted => 409,
            self::ReviewForbidden, self::ReportForbidden => 403,
            self::PhotoProcessingBusy => 503,
        };
    }

    public function title(): string
    {
        return match ($this) {
            self::ListingNotFound => 'Annonce introuvable',
            self::AgencyNotFound => 'Agence introuvable',
            self::ListingIncomplete => 'Annonce incomplète',
            self::ListingStaleVersion => 'Modifiée entre-temps',
            self::ListingArchived => 'Annonce archivée',
            self::ListingCityInvalid => 'Ville inconnue',
            self::ListingUnitInvalid => 'Lot inconnu',
            self::ListingUnitAlreadyListed => 'Lot déjà annoncé',
            self::LeadNotFound => 'Demande introuvable',
            self::ReviewNotFound => 'Avis introuvable',
            self::ReviewAlreadySubmitted => 'Avis déjà déposé',
            self::ReviewForbidden => 'Avis impossible',
            self::ReportAlreadySubmitted => 'Signalement déjà envoyé',
            self::ReportForbidden => 'Signalement impossible',
            self::PhotoNotFound => 'Photo introuvable',
            self::PhotoLimitReached => 'Trop de photos',
            self::PhotoInvalid => 'Photo refusée',
            self::PhotoProcessingBusy => 'Traitement des photos saturé',
        };
    }

    public function detail(): string
    {
        return match ($this) {
            self::ListingNotFound => 'Cette annonce n\'existe pas ou n\'est pas disponible.',
            self::AgencyNotFound => 'Cette agence n\'existe pas ou n\'est pas disponible.',
            self::ListingIncomplete => 'Pour publier, renseignez le titre, le prix, la ville et la capacité d\'accueil.',
            self::ListingStaleVersion => 'L\'annonce a été modifiée depuis sa lecture : rechargez-la avant de renvoyer vos changements.',
            self::ListingArchived => 'Une annonce archivée ne se modifie plus : republiez-la d\'abord.',
            self::ListingCityInvalid => 'La ville indiquée n\'existe pas dans le référentiel.',
            self::ListingUnitInvalid => 'Ce lot n\'existe pas dans votre organisation ou n\'est plus actif.',
            self::ListingUnitAlreadyListed => 'Ce lot a déjà une annonce non archivée : archivez-la ou modifiez-la.',
            self::LeadNotFound => 'Cette demande de visite n\'existe pas.',
            self::ReviewNotFound => 'Vous n\'avez pas encore donné votre avis sur cette annonce.',
            self::ReviewAlreadySubmitted => 'Vous avez déjà donné votre avis sur cette annonce.',
            self::ReviewForbidden => 'Vous ne pouvez pas noter une annonce de votre propre organisation.',
            self::ReportAlreadySubmitted => 'Vous avez déjà envoyé un signalement de ce type pour cette annonce.',
            self::ReportForbidden => 'Vous ne pouvez pas signaler une annonce ou une agence de votre propre organisation.',
            self::PhotoNotFound => 'Cette photo n\'existe pas ou n\'est pas disponible.',
            self::PhotoLimitReached => 'Une annonce porte douze photos au plus : supprimez-en une avant d\'en ajouter.',
            self::PhotoProcessingBusy => 'Trop de photos sont en cours de traitement : réessayez dans quelques secondes.',
            self::PhotoInvalid => 'Ce fichier n\'est pas une photo JPEG, PNG ou WebP exploitable.',
        };
    }
}
