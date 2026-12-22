<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

enum LeadSource: string
{
    case App = 'app';
    case Website = 'website';
    case Phone = 'phone';
    case WalkIn = 'walk_in';
    case Referral = 'referral';
    case Other = 'other';
}
