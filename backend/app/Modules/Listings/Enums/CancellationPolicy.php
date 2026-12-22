<?php

declare(strict_types=1);

namespace App\Modules\Listings\Enums;

enum CancellationPolicy: string
{
    case Flexible = 'flexible';
    case Moderate = 'moderate';
    case Strict = 'strict';

    /**
     * Paliers remboursés, du plus exigeant au moins exigeant : `min_days` jours avant l'arrivée au moins donnent `percent` % ; en deçà du dernier palier, rien.
     *
     * @return list<array{min_days: int, percent: int}>
     */
    public function rules(): array
    {
        return match ($this) {
            self::Flexible => [['min_days' => 1, 'percent' => 100]],
            self::Moderate => [['min_days' => 5, 'percent' => 100]],
            self::Strict => [['min_days' => 7, 'percent' => 50]],
        };
    }

    /**
     * Part remboursée, en pour cent, d'une annulation faite `$joursAvant` jours avant l'arrivée.
     */
    public function refundPercent(int $joursAvant): int
    {
        foreach ($this->rules() as $palier) {
            if ($joursAvant >= $palier['min_days']) {
                return $palier['percent'];
            }
        }

        return 0;
    }
}
