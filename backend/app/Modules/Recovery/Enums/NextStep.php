<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Enums;

enum NextStep: string
{
    case FirstReminder = 'first_reminder';
    case SecondReminder = 'second_reminder';
    case FormalNotice = 'formal_notice';
    case Transmission = 'transmission';
    case FollowUp = 'follow_up';
}
