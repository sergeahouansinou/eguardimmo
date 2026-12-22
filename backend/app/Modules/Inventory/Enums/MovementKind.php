<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Enums;

enum MovementKind: string
{
    case In = 'in';
    case Out = 'out';
    case Adjust = 'adjust';
    case Transfer = 'transfer';
    case Loss = 'loss';
    case Return = 'return';

    /**
     * 1 ajoute au stock, -1 le retire ; l'ajustement fixe un stock absolu et n'a pas de signe.
     */
    public function sign(): int
    {
        return match ($this) {
            self::In, self::Return => 1,
            self::Out, self::Transfer, self::Loss => -1,
            self::Adjust => 0,
        };
    }
}
