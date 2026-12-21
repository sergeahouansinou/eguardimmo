<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Enums;

enum ExportFormat: string
{
    case Pdf = 'pdf';
    case Csv = 'csv';

    public function mimeType(): string
    {
        return match ($this) {
            self::Pdf => 'application/pdf',
            self::Csv => 'text/csv; charset=UTF-8',
        };
    }
}
