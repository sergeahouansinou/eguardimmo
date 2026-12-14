<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Enums;

enum ReminderOutcome: string
{
    case Queued = 'queued';
    case AlreadyReminded = 'already_reminded';
    case NoAccount = 'no_account';
    case NothingDue = 'nothing_due';
}
