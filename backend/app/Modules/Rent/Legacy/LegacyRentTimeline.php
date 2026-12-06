<?php

declare(strict_types=1);

namespace App\Modules\Rent\Legacy;

use stdClass;

/**
 * Ordre dans lequel rejouer anciens avis et paiements : chronologique, l'appel avant les paiements du même jour.
 */
final class LegacyRentTimeline
{
    /**
     * @param  array<int, stdClass>  $avis  par identifiant
     * @param  list<stdClass>  $paiements
     * @param  list<int>  $motifsDeDepot  motifs des paiements qui ne sont pas des loyers
     * @return list<LegacyRentEvent>
     */
    public static function of(array $avis, array $paiements, array $motifsDeDepot): array
    {
        $premiers = [];

        foreach ($paiements as $paiement) {
            $jour = LegacyRentValues::date($paiement->payment_date);
            $lie = (int) $paiement->receipt_id;

            if ($jour !== null && $paiement->deleted_at === null && isset($avis[$lie])
                && $paiement->user_announce_id === $avis[$lie]->user_announce_id
                && ! in_array((int) $paiement->payment_reason_id, $motifsDeDepot, true)) {
                $premiers[$lie] = min($premiers[$lie] ?? $jour, $jour);
            }
        }

        $evenements = [];

        foreach ($avis as $id => $ligne) {
            $saisi = LegacyRentValues::date($ligne->created_at) ?? LegacyRentValues::date($ligne->month_start) ?? '1970-01-01';
            $appel = $ligne->cancelled_at === null ? min($saisi, $premiers[$id] ?? $saisi) : $saisi;
            $evenements[] = new LegacyRentEvent($appel, false, $ligne, $appel !== $saisi);
        }

        foreach ($paiements as $ligne) {
            $date = LegacyRentValues::date($ligne->payment_date) ?? LegacyRentValues::date($ligne->created_at) ?? '1970-01-01';
            $evenements[] = new LegacyRentEvent($date, true, $ligne);
        }

        usort($evenements, fn (LegacyRentEvent $a, LegacyRentEvent $b): int => [$a->date, $a->isPayment, $a->row->id] <=> [$b->date, $b->isPayment, $b->row->id]);

        return $evenements;
    }
}
