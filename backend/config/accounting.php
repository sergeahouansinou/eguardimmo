<?php

declare(strict_types=1);

return [
    'gotenberg' => [
        'url' => (string) (env('ACCOUNTING_GOTENBERG_URL') ?: env('RENT_GOTENBERG_URL', '')),
        'timeout' => min(15, (int) env('ACCOUNTING_GOTENBERG_TIMEOUT', 15)),
    ],

    'export_max_rows' => (int) env('ACCOUNTING_EXPORT_MAX_ROWS', 20000),
];
