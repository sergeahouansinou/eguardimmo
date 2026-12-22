<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Enums;

enum SettingsSection: string
{
    case General = 'general';
    case Billing = 'billing';
    case Charges = 'charges';
    case Deposit = 'deposit';
    case Irl = 'irl';
    case Notifications = 'notifications';
}
