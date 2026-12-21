<?php

declare(strict_types=1);

namespace App\Modules\Leases\Support;

use App\Modules\Leases\Enums\ErrorCode;
use App\Shared\Pdf\GotenbergRenderer;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\View;

/**
 * Fiche de synthèse d'un bail : produite à la demande, jamais stockée, rendue par Gotenberg comme la lettre de congé.
 */
final readonly class LeaseContracts
{
    public function __construct(
        private LeaseContractSheet $fiche,
        private GotenbergRenderer $gotenberg,
    ) {}

    public function pdf(LeaseView $vue): string
    {
        $html = View::make('leases::lease-contract', ['s' => $this->fiche->of($vue, CarbonImmutable::today())])->render();

        return $this->gotenberg->render($html, config('leases.gotenberg.url'), config('leases.gotenberg.timeout'), 'LEASES_GOTENBERG_URL')
            ?? throw ErrorCode::LeaseContractUnavailable->problem();
    }

    public static function filename(string $reference): string
    {
        return 'bail-'.(trim((string) preg_replace('/[^A-Za-z0-9._-]+/', '-', $reference), '-') ?: 'sans-reference').'.pdf';
    }
}
