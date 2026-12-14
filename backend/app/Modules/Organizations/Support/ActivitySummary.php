<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

/**
 * Détail d'une ligne de la liste : quelques valeurs choisies par action (rôle, montant, mode, volumes), jamais de texte libre
 * ni de nom de fichier.
 */
final class ActivitySummary
{
    private const array METADATA = ['method', 'rows', 'from', 'to', 'count', 'kind', 'type'];

    /**
     * @param  array<string, mixed>|null  $changes
     * @param  array<string, mixed>|null  $metadata
     * @return array<string, mixed>|null
     */
    public static function of(string $action, ?array $changes, ?array $metadata): ?array
    {
        $changements = ActivityRedactor::changes($changes) ?? [];
        $resume = array_intersect_key(ActivityRedactor::metadata($action, $metadata), array_flip(self::METADATA));
        $resume = array_filter($resume, fn (mixed $v): bool => $v !== null);

        if (str_starts_with($action, 'organization_member.') && isset($changements['role'])) {
            $resume['role'] = $changements['role'];
        }

        if (str_starts_with($action, 'rent_payment.')) {
            $montant = $changements['amount']['new'] ?? null;
            $devise = $changements['currency']['new'] ?? null;

            if ((is_int($montant) || (is_string($montant) && ctype_digit($montant))) && is_string($devise)) {
                $resume['amount'] = ['amount' => (int) $montant, 'currency' => $devise];
            }

            if (is_string($changements['method']['new'] ?? null)) {
                $resume['method'] = $changements['method']['new'];
            }
        }

        return $resume === [] ? null : $resume;
    }
}
