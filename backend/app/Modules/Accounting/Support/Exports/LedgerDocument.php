<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support\Exports;

use App\Modules\Accounting\Data\AccountLedgerData;
use App\Modules\Accounting\Data\ExportDocumentData;
use App\Modules\Accounting\Data\ExportRowData;
use App\Modules\Accounting\Data\LedgerLineData;
use App\Modules\Accounting\Enums\ExportRowKind;
use Money\Money;

final class LedgerDocument
{
    public static function build(AccountLedgerData $livre): ExportDocumentData
    {
        $devise = $livre->closing->getCurrency()->getCode();
        $lignes = [self::resume('Solde d\'ouverture du compte', null, null, null, $livre->opening)];
        $nombre = 0;

        foreach ($livre->groups as $groupe) {
            $nom = $groupe->partyName ?? '';
            $lignes[] = new ExportRowData(ExportRowKind::Heading, [$groupe->partyId === null ? 'Sans tiers' : 'Tiers : '.($groupe->partyName ?? $groupe->partyId)], $nom);
            $lignes[] = self::resume('Solde d\'ouverture', $nom, null, null, $groupe->opening);

            foreach ($groupe->lines as $ligne) {
                $lignes[] = self::ligne($ligne, $nom);
                $nombre++;
            }

            $lignes[] = self::resume('Total du tiers', $nom, $groupe->debit, $groupe->credit, $groupe->closing);
        }

        $lignes[] = self::resume('Total du compte', null, $livre->debit, $livre->credit, $livre->closing);

        return new ExportDocumentData(
            'Grand livre',
            ['Compte '.$livre->code.' — '.$livre->label, Period::label($livre->from, $livre->to), 'Devise : '.$devise],
            ['Date', 'Journal', 'Pièce', 'Libellé', 'Débit', 'Crédit', 'Solde', 'Lettrage'],
            $lignes,
            $nombre,
            'Tiers',
        );
    }

    private static function ligne(LedgerLineData $ligne, string $groupe): ExportRowData
    {
        return new ExportRowData(ExportRowKind::Line, [
            $ligne->date,
            JournalLabels::of($ligne->journal),
            $ligne->reference,
            $ligne->label,
            self::nonNul($ligne->debit),
            self::nonNul($ligne->credit),
            $ligne->balance,
            $ligne->matchCode,
        ], $groupe);
    }

    private static function resume(string $libelle, ?string $groupe, ?Money $debit, ?Money $credit, Money $solde): ExportRowData
    {
        return new ExportRowData(ExportRowKind::Summary, ['', '', '', $libelle, $debit, $credit, $solde, null], $groupe);
    }

    private static function nonNul(Money $montant): ?Money
    {
        return $montant->isZero() ? null : $montant;
    }
}
