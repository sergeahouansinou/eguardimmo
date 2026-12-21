<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support\Exports;

use App\Modules\Accounting\Data\AccountMovementData;
use App\Modules\Accounting\Data\AccountSummaryData;
use App\Modules\Accounting\Data\ExportDocumentData;
use App\Modules\Accounting\Data\ExportRowData;
use App\Modules\Accounting\Enums\ExportRowKind;
use App\Modules\Accounting\Enums\Side;
use Carbon\CarbonImmutable;
use Money\Currency;
use Money\Money;

final class TrialBalanceDocument
{
    /**
     * @param  list<AccountSummaryData>  $comptes  avec mouvements sur la période
     */
    public static function build(array $comptes, Currency $devise, CarbonImmutable $from, CarbonImmutable $to): ExportDocumentData
    {
        $lignes = [];
        $debits = $credits = new Money(0, $devise);

        foreach ($comptes as $compte) {
            $mouvement = self::mouvement($compte, $devise);

            if ($mouvement === null) {
                continue;
            }

            $lignes[] = new ExportRowData(ExportRowKind::Line, [
                $compte->code,
                $compte->label,
                $compte->role->normalSide() === Side::Debit ? 'Débit' : 'Crédit',
                $mouvement->opening,
                $mouvement->debit,
                $mouvement->credit,
                $mouvement->closing,
            ]);
            $debits = $debits->add($mouvement->debit);
            $credits = $credits->add($mouvement->credit);
        }

        $nombre = count($lignes);
        $lignes[] = new ExportRowData(ExportRowKind::Summary, ['', 'Total', '', null, $debits, $credits, null]);

        return new ExportDocumentData(
            'Balance générale',
            [Period::label($from, $to), 'Devise : '.$devise->getCode(), 'Soldes exprimés dans le sens normal de chaque compte.'],
            ['Compte', 'Libellé', 'Sens', 'Solde initial', 'Débit', 'Crédit', 'Solde final'],
            $lignes,
            $nombre,
        );
    }

    private static function mouvement(AccountSummaryData $compte, Currency $devise): ?AccountMovementData
    {
        foreach ($compte->movements ?? [] as $mouvement) {
            if ($mouvement->closing->getCurrency()->equals($devise)) {
                return $mouvement->opening->isZero() && $mouvement->debit->isZero() && $mouvement->credit->isZero() && $mouvement->closing->isZero() ? null : $mouvement;
            }
        }

        return null;
    }
}
