<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Queries;

use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Recovery\Data\DebtorData;
use App\Modules\Recovery\Data\DebtorsData;
use App\Modules\Recovery\Data\Receivable;
use App\Modules\Recovery\Support\Receivables;
use Carbon\CarbonImmutable;
use Money\Money;

/**
 * Dette échue de chaque locataire : toutes les créances impayées (échéances et factures, lues aux registres de Rent et
 * d'Invoicing) regroupées par partie, et réparties par ancienneté. Les créances sans partie sont comptées à part.
 */
final readonly class Debtors
{
    private const array TRANCHES = ['0_30', '31_90', 'over_90'];

    public function __construct(private Receivables $creances, private PartyDirectory $parties, private OrganizationDirectory $organisations, private int $lot = 500) {}

    public function of(CarbonImmutable $today): DebtorsData
    {
        $zero = new Money(0, $this->organisations->currency());
        $tranches = array_fill_keys(self::TRANCHES, ['outstanding' => $zero, 'items' => 0]);
        /** @var array<string, array{outstanding: Money, items: int, oldest: string}> $parPartie */
        $parPartie = [];
        $total = $zero;
        $nombre = 0;
        $sansPartie = 0;
        $resteSansPartie = $zero;
        $apres = null;

        do {
            $lues = $this->creances->overdue($today, null, $apres, $this->lot);

            foreach ($lues as $creance) {
                $total = $total->add($creance->outstanding);
                $nombre++;
                $tranche = self::trancheDe($creance, $today);
                $tranches[$tranche] = ['outstanding' => $tranches[$tranche]['outstanding']->add($creance->outstanding), 'items' => $tranches[$tranche]['items'] + 1];

                if ($creance->partyId === null) {
                    $sansPartie++;
                    $resteSansPartie = $resteSansPartie->add($creance->outstanding);

                    continue;
                }

                $actuel = $parPartie[$creance->partyId] ?? null;
                $parPartie[$creance->partyId] = $actuel === null
                    ? ['outstanding' => $creance->outstanding, 'items' => 1, 'oldest' => $creance->dueDate]
                    : ['outstanding' => $actuel['outstanding']->add($creance->outstanding), 'items' => $actuel['items'] + 1, 'oldest' => min($actuel['oldest'], $creance->dueDate)];
            }

            $apres = $lues === [] ? null : $lues[array_key_last($lues)]->id;
        } while ($lues !== []);

        $noms = $parPartie === [] ? [] : $this->parties->findMany(array_keys($parPartie));
        $debiteurs = [];

        foreach ($parPartie as $id => $dette) {
            $debiteurs[] = new DebtorData($id, ($noms[$id] ?? null)?->displayName, $dette['outstanding'], $dette['items'], $dette['oldest']);
        }

        usort($debiteurs, fn (DebtorData $a, DebtorData $b): int => $b->outstanding->compare($a->outstanding) ?: strcmp($a->partyId, $b->partyId));

        return new DebtorsData($debiteurs, $total, $nombre, $tranches, $sansPartie, $resteSansPartie);
    }

    private static function trancheDe(Receivable $creance, CarbonImmutable $today): string
    {
        $jours = (int) CarbonImmutable::parse($creance->dueDate)->diffInDays($today);

        return match (true) {
            $jours <= 30 => '0_30',
            $jours <= 90 => '31_90',
            default => 'over_90',
        };
    }
}
