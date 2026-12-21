<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

enum ReportReason: string
{
    case Scam = 'scam';
    case DuplicateOrOffTopic = 'duplicate_or_off_topic';
    case Misleading = 'misleading';
    case OffensiveOrIllegal = 'offensive_or_illegal';
    case AlreadyPublished = 'already_published';
    case Other = 'other';
}
