<?php

declare(strict_types=1);

namespace App\Modules\Leases\Enums;

use App\Modules\Leases\Jurisdictions\Fr\FurnishedResidentialRegime;
use App\Modules\Leases\Jurisdictions\Fr\MobilityLeaseRegime;
use App\Modules\Leases\Jurisdictions\Fr\UnfurnishedResidentialRegime;

enum LettingKind: string
{
    case Furnished = 'furnished';
    case Unfurnished = 'unfurnished';

    public static function fromRegime(string $regimeKey): ?self
    {
        return match ($regimeKey) {
            FurnishedResidentialRegime::KEY, MobilityLeaseRegime::KEY => self::Furnished,
            UnfurnishedResidentialRegime::KEY => self::Unfurnished,
            default => null,
        };
    }
}
