<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support\Exports;

use App\Modules\Accounting\Data\ExportDocumentData;
use App\Modules\Accounting\Data\ExportRowData;
use App\Modules\Accounting\Data\LeaseStatementData;
use App\Modules\Accounting\Enums\ExportRowKind;
use Money\Money;

final class LeaseStatementDocument
{
    public static function build(LeaseStatementData $situation): ExportDocumentData
    {
        $lignes = [self::resume('Solde d\'ouverture', $situation->opening)];

        foreach ($situation->lines as $ligne) {
            $lignes[] = new ExportRowData(ExportRowKind::Line, [
                $ligne->date,
                JournalLabels::of($ligne->journal),
                $ligne->reference,
                $ligne->label,
                $ligne->debit->isZero() ? null : $ligne->debit,
                $ligne->credit->isZero() ? null : $ligne->credit,
                $ligne->balance,
            ]);
        }

        $lignes[] = self::resume('Solde de clôture', $situation->closing);

        return new ExportDocumentData(
            'Situation du bail',
            ['Bail : '.$situation->leaseId, Period::label($situation->from, $situation->to), 'Devise : '.$situation->closing->getCurrency()->getCode()],
            ['Date', 'Journal', 'Pièce', 'Libellé', 'Débit', 'Crédit', 'Solde'],
            $lignes,
            count($situation->lines),
        );
    }

    private static function resume(string $libelle, Money $solde): ExportRowData
    {
        return new ExportRowData(ExportRowKind::Summary, ['', '', '', $libelle, null, null, $solde], null);
    }
}
