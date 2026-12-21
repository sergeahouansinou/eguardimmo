<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support\Attestations;

use Illuminate\Support\Facades\View;

final class AttestationHtml
{
    /**
     * Le HTML ne lit que l'instantané : même contenu, même pièce.
     *
     * @param  array<string, mixed>  $instantane
     */
    public function render(array $instantane): string
    {
        return View::make('reporting::attestation', ['s' => $instantane])->render();
    }
}
