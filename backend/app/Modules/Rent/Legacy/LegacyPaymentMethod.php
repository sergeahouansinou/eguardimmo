<?php

declare(strict_types=1);

namespace App\Modules\Rent\Legacy;

use App\Modules\Rent\Enums\PaymentMethod;
use Illuminate\Support\Str;

final class LegacyPaymentMethod
{
    /**
     * Moyen de paiement d'après son ancien libellé français ; `exact` faux : aucun équivalent, repris au plus proche.
     *
     * @return array{method: PaymentMethod, exact: bool}
     */
    public static function of(?string $libelle): array
    {
        $cle = Str::lower(Str::ascii($libelle ?? ''));

        return match (true) {
            $cle === 'especes' => ['method' => PaymentMethod::Cash, 'exact' => true],
            $cle === 'cheque' => ['method' => PaymentMethod::Cheque, 'exact' => true],
            str_starts_with($cle, 'virement') => ['method' => PaymentMethod::Transfer, 'exact' => true],
            $cle === 'carte bancaire' => ['method' => PaymentMethod::Card, 'exact' => true],
            $cle === 'stripe' => ['method' => PaymentMethod::Card, 'exact' => false],
            default => ['method' => PaymentMethod::Transfer, 'exact' => false],
        };
    }
}
