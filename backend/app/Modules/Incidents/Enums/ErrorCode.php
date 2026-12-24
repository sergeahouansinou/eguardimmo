<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Enums;

use App\Shared\Http\ApiProblem;

enum ErrorCode: string
{
    case IncidentNotFound = 'incident_not_found';
    case UnitInvalid = 'incident_unit_invalid';
    case StatusUnchanged = 'incident_status_unchanged';
    case VersionConflict = 'incident_version_conflict';
    case IdempotencyKeyReused = 'idempotency_key_reused';

    public function problem(): ApiProblem
    {
        return new ApiProblem($this->value, $this->status(), $this->title(), $this->detail());
    }

    public function status(): int
    {
        return match ($this) {
            self::IncidentNotFound => 404,
            self::UnitInvalid => 422,
            self::StatusUnchanged, self::VersionConflict, self::IdempotencyKeyReused => 409,
        };
    }

    public function title(): string
    {
        return match ($this) {
            self::IncidentNotFound => 'Incident introuvable',
            self::UnitInvalid => 'Lot invalide',
            self::StatusUnchanged => 'Statut inchangé',
            self::VersionConflict => 'Modifié entre-temps',
            self::IdempotencyKeyReused => 'Clé d\'idempotence réutilisée',
        };
    }

    public function detail(): string
    {
        return match ($this) {
            self::IncidentNotFound => 'Cet incident n\'existe pas dans votre organisation.',
            self::UnitInvalid => 'Le lot indiqué n\'existe pas dans votre organisation.',
            self::StatusUnchanged => 'L\'incident a déjà ce statut.',
            self::VersionConflict => 'L\'incident a été modifié depuis sa lecture : rechargez-le avant de renvoyer votre changement.',
            self::IdempotencyKeyReused => 'Cette clé a déjà servi pour une demande différente.',
        };
    }
}
