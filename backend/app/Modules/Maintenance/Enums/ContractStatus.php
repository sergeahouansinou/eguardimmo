<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Enums;

enum ContractStatus: string
{
    case Draft = 'draft';
    case Active = 'active';
    case Expired = 'expired';
    case Terminated = 'terminated';
    case Renewed = 'renewed';

    public function isEditable(): bool
    {
        return $this === self::Draft || $this === self::Active;
    }
}
