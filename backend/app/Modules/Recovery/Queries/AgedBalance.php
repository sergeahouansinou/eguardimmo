<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Queries;

use App\Modules\Recovery\Data\AgedBalanceData;
use App\Modules\Recovery\Data\DebtRowData;
use App\Modules\Recovery\Data\Receivable;
use App\Modules\Recovery\Support\Aging;
use Carbon\CarbonImmutable;
use Money\Money;

/**
 * Balance âgée des locataires : reste dû échu par bail et par tranche d'ancienneté de l'échéance, à aujourd'hui ou à une date
 * passée, du plus gros au plus petit.
 */
final readonly class AgedBalance
{
    public function __construct(
        private DebtBook $livre,
        private DebtRows $rangees,
    ) {}

    public function of(CarbonImmutable $asOf, bool $historical = false): AgedBalanceData
    {
        $livre = $this->livre->read($asOf, $historical);
        $zero = new Money(0, $livre->total->getCurrency());
        $tranches = array_fill_keys(array_keys(Aging::BUCKETS), ['outstanding' => $zero, 'items' => 0]);

        foreach ($livre->overdue as $creance) {
            $cle = self::trancheDe($creance, $asOf);
            $tranches[$cle] = ['outstanding' => $tranches[$cle]['outstanding']->add($creance->outstanding), 'items' => $tranches[$cle]['items'] + 1];
        }

        $rangees = $this->rangees->of($livre->lines, $asOf, $historical);
        usort($rangees, fn (DebtRowData $a, DebtRowData $b): int => $b->line->outstanding->compare($a->line->outstanding) ?: strcmp($a->line->leaseId, $b->line->leaseId));
        $nonEchu = $zero;

        foreach ($rangees as $rangee) {
            $nonEchu = $nonEchu->add($rangee->line->notDue);
        }

        return new AgedBalanceData($rangees, $livre->total, count($livre->overdue), $tranches, $livre->unassignedItems, $livre->unassignedOutstanding, $nonEchu);
    }

    public static function trancheDe(Receivable $creance, CarbonImmutable $asOf): string
    {
        return Aging::keyOf(Aging::days($creance->dueDate, $asOf), Aging::BUCKETS);
    }
}
