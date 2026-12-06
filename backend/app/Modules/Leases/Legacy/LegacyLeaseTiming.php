<?php

declare(strict_types=1);

namespace App\Modules\Leases\Legacy;

use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Enums\NoticeGivenBy;
use Carbon\CarbonImmutable;
use stdClass;

/**
 * Statut, période et préavis d'un ancien bail. Les anciennes dates de fin sont incluses, `ends_on` est exclu.
 */
final class LegacyLeaseTiming
{
    private const array DEFAULT_MONTHS = ['nu' => 36, 'meuble' => 12, 'mobilite' => 10];

    /** @var list<string> */
    public array $anomalies = [];

    public LeaseStatus $status = LeaseStatus::Signed;

    public ?string $endsOn = null;

    public bool $tacitRenewal = false;

    public int $durationMonths = 1;

    public int $dueDay = 1;

    /** @var array{received: string, by: NoticeGivenBy, departure: string, reason: string}|null */
    public ?array $notice = null;

    private function __construct() {}

    /**
     * @return self|string les dates du bail, ou le motif du rejet
     */
    public static function of(stdClass $ligne, string $debut, LegacyLeaseSchedule $voisinage, CarbonImmutable $today): self|string
    {
        $temps = new self;
        $finContractuelle = LegacyValues::date($ligne->end_date);

        if ((bool) $ligne->is_in) {
            $temps->occupied($ligne, $finContractuelle, $today);
        } else {
            $motif = $temps->left($ligne, $debut, $finContractuelle, $voisinage);

            if ($motif !== null) {
                return $motif;
            }
        }

        $temps->duration($ligne, $debut, $finContractuelle);
        $temps->dueDayOf($ligne);
        $temps->noticeOf($ligne, $today);

        return $temps;
    }

    private function occupied(stdClass $ligne, ?string $finContractuelle, CarbonImmutable $today): void
    {
        if ($ligne->go_out_date !== null) {
            $this->anomalies[] = 'Bail occupé qui porte une date de sortie : la date de sortie est ignorée.';
        }

        $this->tacitRenewal = (bool) $ligne->tacit_renewal_enabled;

        if ($this->tacitRenewal && $ligne->bail_type === 'mobilite') {
            $this->tacitRenewal = false;
            $this->anomalies[] = 'Bail mobilité marqué en reconduction tacite : la reconduction est retirée.';
        }

        if ($this->tacitRenewal) {
            return;
        }

        if ($finContractuelle === null) {
            $this->anomalies[] = 'Bail occupé sans reconduction ni date de fin : repris sans terme.';

            return;
        }

        if ($finContractuelle < $today->toDateString()) {
            $this->anomalies[] = 'Bail occupé dont l\'échéance contractuelle est dépassée : repris sans terme.';

            return;
        }

        $this->endsOn = CarbonImmutable::parse($finContractuelle)->addDay()->toDateString();
    }

    private function left(stdClass $ligne, string $debut, ?string $finContractuelle, LegacyLeaseSchedule $voisinage): ?string
    {
        $this->status = LeaseStatus::Terminated;
        $sortie = LegacyValues::date($ligne->go_out_date);

        if ($sortie === null) {
            if ($finContractuelle === null) {
                return 'Bail sorti sans date de sortie ni date de fin.';
            }

            $sortie = $finContractuelle;
            $this->anomalies[] = 'Bail sorti sans date de sortie : la date de fin du contrat est retenue.';
        }

        $successeur = $voisinage->renewalStart((int) $ligne->id);

        if ($successeur !== null && $successeur > $debut && $successeur <= $sortie) {
            $this->endsOn = $successeur;
            $this->anomalies[] = 'Bail renouvelé : il se termine au début de son successeur.';
        } elseif ($sortie > $debut && $voisinage->someoneElseStartsOn($ligne, $sortie)) {
            $this->endsOn = $sortie;
            $this->anomalies[] = 'Sortie le jour d\'une nouvelle entrée sur le même lot : le jour de sortie revient au nouveau bail.';
        } elseif ($sortie >= $debut) {
            $this->endsOn = CarbonImmutable::parse($sortie)->addDay()->toDateString();
        } else {
            $this->status = LeaseStatus::Cancelled;
            $this->anomalies[] = 'Date de sortie antérieure au début : bail repris comme annulé.';
        }

        return null;
    }

    private function duration(stdClass $ligne, string $debut, ?string $finContractuelle): void
    {
        $defaut = self::DEFAULT_MONTHS[$ligne->bail_type] ?? 12;

        if ($finContractuelle === null || $finContractuelle <= $debut) {
            $this->durationMonths = $defaut;
            $this->anomalies[] = 'Durée inconnue : durée de droit commun du type de bail retenue.';

            return;
        }

        $depart = CarbonImmutable::parse($debut);
        $mois = max(1, (int) round($depart->diffInMonths(CarbonImmutable::parse($finContractuelle)->addDay())));
        $terme = $depart->addMonthsNoOverflow($mois);

        if (abs($terme->diffInDays(CarbonImmutable::parse($finContractuelle))) > 1) {
            $this->anomalies[] = 'Durée du contrat arrondie au mois le plus proche.';
        }

        $this->durationMonths = $mois;
    }

    private function dueDayOf(stdClass $ligne): void
    {
        $jour = $ligne->rent_paid_at === null ? null : (int) $ligne->rent_paid_at;

        if ($jour === null || $jour < 1) {
            $this->anomalies[] = 'Jour d\'échéance absent : le 1er du mois est retenu.';

            return;
        }

        if ($jour > 28) {
            $this->anomalies[] = 'Jour d\'échéance après le 28 : ramené au 28.';
        }

        $this->dueDay = min($jour, 28);
    }

    private function noticeOf(stdClass $ligne, CarbonImmutable $today): void
    {
        $recu = LegacyValues::date($ligne->notice_sent_date);
        $prevu = LegacyValues::date($ligne->notice_due_date);
        $motif = LegacyValues::text($ligne->termination_reason);

        if ($recu === null && $prevu === null) {
            return;
        }

        $auteur = match (true) {
            $motif === 'tenant' => NoticeGivenBy::Tenant,
            $motif !== null && str_starts_with($motif, 'landlord') => NoticeGivenBy::Landlord,
            default => null,
        };

        $depart = match ($this->status) {
            LeaseStatus::Terminated => $this->endsOn,
            LeaseStatus::Signed => $prevu === null || $prevu < $today->toDateString() ? null : CarbonImmutable::parse($prevu)->addDay()->toDateString(),
            default => null,
        };

        if ($recu === null || $auteur === null || $depart === null) {
            $this->anomalies[] = 'Préavis incomplet ou dépassé : conservé dans la note du bail seulement.';

            return;
        }

        $this->notice = ['received' => $recu, 'by' => $auteur, 'departure' => $depart, 'reason' => "Congé repris de l'ancienne application (motif : {$motif})."];
    }
}
