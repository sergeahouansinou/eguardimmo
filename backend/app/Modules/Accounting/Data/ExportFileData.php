<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

final readonly class ExportFileData
{
    public function __construct(
        public string $content,
        public string $mimeType,
        public string $filename,
    ) {}
}
