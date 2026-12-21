<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support;

use App\Modules\Accounting\Data\ExportDocumentData;
use App\Modules\Accounting\Data\ExportRowData;
use App\Modules\Accounting\Enums\ExportRowKind;
use Carbon\CarbonImmutable;
use Money\Money;

final class ExportCsv
{
    public static function render(ExportDocumentData $document): string
    {
        $groupe = $document->groupColumn !== null;
        $lignes = [$groupe ? [$document->groupColumn, ...$document->columns] : $document->columns];

        foreach ($document->rows as $ligne) {
            if ($ligne->kind === ExportRowKind::Heading) {
                continue;
            }

            $lignes[] = self::cells($ligne, $groupe);
        }

        return Csv::render($lignes);
    }

    /**
     * @return list<string|Money|CarbonImmutable|null>
     */
    private static function cells(ExportRowData $ligne, bool $groupe): array
    {
        return $groupe ? [$ligne->group ?? '', ...$ligne->cells] : $ligne->cells;
    }
}
