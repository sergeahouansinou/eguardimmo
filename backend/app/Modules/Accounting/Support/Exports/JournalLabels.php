<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support\Exports;

use App\Modules\Accounting\Enums\Journal;

final class JournalLabels
{
    public static function of(Journal $journal): string
    {
        return match ($journal) {
            Journal::Rent => 'Loyers',
            Journal::Bank => 'Banque',
            Journal::Fees => 'Honoraires',
            Journal::Deposits => 'Dépôts de garantie',
            Journal::Recovery => 'Recouvrement',
            Journal::Adjustments => 'Opérations diverses',
            Journal::Purchases => 'Achats',
        };
    }
}
