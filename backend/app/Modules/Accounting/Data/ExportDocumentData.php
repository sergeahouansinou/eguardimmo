<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

final readonly class ExportDocumentData
{
    /**
     * @param  list<string>  $subtitles
     * @param  list<string>  $columns
     * @param  list<ExportRowData>  $rows
     * @param  int  $lineCount  nombre de lignes de détail, hors titres et totaux
     * @param  ?string  $groupColumn  en-tête de la colonne de groupe ajoutée au CSV ; null = aucune
     */
    public function __construct(
        public string $title,
        public array $subtitles,
        public array $columns,
        public array $rows,
        public int $lineCount,
        public ?string $groupColumn = null,
    ) {}
}
