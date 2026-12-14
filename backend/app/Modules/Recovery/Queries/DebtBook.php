<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Queries;

use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Recovery\Data\DebtBookData;
use App\Modules\Recovery\Data\DebtLineData;
use App\Modules\Recovery\Data\Receivable;
use App\Modules\Recovery\Support\Receivables;
use Carbon\CarbonImmutable;
use Money\Money;

/**
 * Créances de l'organisation regroupées par bail et par locataire, à aujourd'hui ou à une date passée.
 */
final readonly class DebtBook
{
    public function __construct(
        private Receivables $creances,
        private OrganizationDirectory $organisations,
        private int $lot = 500,
    ) {}

    public function read(CarbonImmutable $asOf, bool $historical = false, ?string $leaseId = null): DebtBookData
    {
        $zero = new Money(0, $this->organisations->currency());
        /** @var array<string, array{party: string, lease: string, items: list<Receivable>, outstanding: Money, notDue: Money, oldest: string|null}> $lignes */
        $lignes = [];
        $echues = [];
        $total = $zero;
        $sansPartie = 0;
        $resteSansPartie = $zero;
        $jour = $asOf->toDateString();
        $horizon = CarbonImmutable::parse('9999-12-31');
        $apres = null;

        do {
            $lues = $historical
                ? $this->creances->calledAsOf($asOf, $apres, $this->lot)
                : $this->creances->overdue($horizon, $leaseId, $apres, $this->lot);

            foreach ($lues as $creance) {
                if (! $creance->outstanding->isPositive()) {
                    continue;
                }

                $echue = $creance->dueDate < $jour;

                if ($echue) {
                    $echues[] = $creance;
                    $total = $total->add($creance->outstanding);
                }

                if ($creance->partyId === null) {
                    if ($echue) {
                        $sansPartie++;
                        $resteSansPartie = $resteSansPartie->add($creance->outstanding);
                    }

                    continue;
                }

                $cle = $creance->partyId.'|'.$creance->leaseId;
                $ligne = $lignes[$cle] ?? ['party' => $creance->partyId, 'lease' => $creance->leaseId, 'items' => [], 'outstanding' => $zero, 'notDue' => $zero, 'oldest' => null];

                if ($echue) {
                    $ligne['items'][] = $creance;
                    $ligne['outstanding'] = $ligne['outstanding']->add($creance->outstanding);
                    $ligne['oldest'] = $ligne['oldest'] === null ? $creance->dueDate : min($ligne['oldest'], $creance->dueDate);
                } else {
                    $ligne['notDue'] = $ligne['notDue']->add($creance->outstanding);
                }

                $lignes[$cle] = $ligne;
            }

            $apres = $lues === [] ? null : $lues[array_key_last($lues)]->id;
        } while ($lues !== []);

        $dettes = [];

        foreach ($lignes as $ligne) {
            if ($ligne['items'] !== []) {
                $dettes[] = new DebtLineData($ligne['party'], $ligne['lease'], $ligne['items'], $ligne['outstanding'], $ligne['notDue'], $ligne['oldest']);
            }
        }

        return new DebtBookData($dettes, $echues, $total, $sansPartie, $resteSansPartie);
    }
}
