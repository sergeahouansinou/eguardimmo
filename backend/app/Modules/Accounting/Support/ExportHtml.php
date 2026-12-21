<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support;

use App\Modules\Accounting\Data\ExportDocumentData;
use App\Modules\Accounting\Data\ExportRowData;
use App\Modules\Accounting\Enums\ExportRowKind;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\View;
use Money\Money;

final class ExportHtml
{
    public function render(ExportDocumentData $document): string
    {
        $numeriques = array_fill(0, count($document->columns), false);

        foreach ($document->rows as $ligne) {
            foreach ($ligne->cells as $indice => $cellule) {
                if ($ligne->kind !== ExportRowKind::Heading && $cellule instanceof Money) {
                    $numeriques[$indice] = true;
                }
            }
        }

        return View::make('accounting::export', [
            'titre' => $document->title,
            'sousTitres' => $document->subtitles,
            'colonnes' => $document->columns,
            'numeriques' => $numeriques,
            'lignes' => array_map(fn (ExportRowData $ligne): array => [
                'genre' => $ligne->kind->value,
                'cellules' => array_map(self::texte(...), $ligne->cells),
            ], $document->rows),
            'edite' => CarbonImmutable::now()->format('d/m/Y'),
        ])->render();
    }

    private static function texte(string|Money|CarbonImmutable|null $cellule): string
    {
        return match (true) {
            $cellule instanceof Money => AmountText::grouped($cellule),
            $cellule instanceof CarbonImmutable => $cellule->format('d/m/Y'),
            default => (string) $cellule,
        };
    }
}
