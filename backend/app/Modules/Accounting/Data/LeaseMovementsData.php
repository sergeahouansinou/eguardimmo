<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use Money\Money;

final readonly class LeaseMovementsData
{
    /**
     * @param  Money  $opening  solde avant la période
     * @param  Money  $debit  débits de la période, hors filtres d'affichage
     * @param  string  $asOf  Y-m-d, date du résumé
     * @param  Money  $balance  solde à cette date, toute la vie du bail
     * @param  Money  $called  appelé net des avoirs et annulations depuis l'entrée
     * @param  Money  $paid  règlements non annulés depuis l'entrée
     * @param  ?string  $lastPaymentOn  Y-m-d
     */
    public function __construct(
        public Money $opening,
        public Money $debit,
        public Money $credit,
        public Money $closing,
        public string $asOf,
        public Money $balance,
        public Money $called,
        public Money $paid,
        public Money $depositHeld,
        public ?string $lastPaymentOn,
        public LinePageData $page,
    ) {}
}
