<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support;

use App\Modules\Accounting\Enums\ErrorCode;
use App\Shared\Pdf\GotenbergRenderer;

final readonly class PdfRenderer
{
    public function __construct(private GotenbergRenderer $gotenberg) {}

    public function render(string $html): string
    {
        return $this->gotenberg->render($html, config('accounting.gotenberg.url'), config('accounting.gotenberg.timeout'), 'ACCOUNTING_GOTENBERG_URL')
            ?? throw ErrorCode::PdfUnavailable->problem();
    }
}
