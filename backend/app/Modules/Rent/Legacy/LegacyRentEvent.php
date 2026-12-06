<?php

declare(strict_types=1);

namespace App\Modules\Rent\Legacy;

use stdClass;

final readonly class LegacyRentEvent
{
    /**
     * @param  string  $date  Y-m-d, date comptable de l'événement
     * @param  bool  $early  appel avancé à la date d'un paiement antérieur à la saisie de l'avis
     */
    public function __construct(
        public string $date,
        public bool $isPayment,
        public stdClass $row,
        public bool $early = false,
    ) {}
}
