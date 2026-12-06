<?php

declare(strict_types=1);

namespace App\Modules\Rent\Legacy;

use App\Modules\Accounting\Data\EntryData;
use App\Modules\Accounting\Data\LineData;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\ItemType;
use App\Modules\Accounting\Enums\Journal;
use App\Modules\Accounting\Enums\OnClosedPeriod;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\PublicApi\Ledger;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Leases\PublicApi\LegacyAmounts;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Rent\Enums\InstallmentKind;
use App\Modules\Rent\Enums\InstallmentStatus;
use App\Modules\Rent\Enums\LineSemantic;
use App\Modules\Rent\Models\Installment;
use App\Shared\Audit\RecordAudit;
use App\Shared\Http\ApiProblem;
use App\Shared\Legacy\LegacyImport;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use stdClass;

/**
 * Un ancien avis devient une échéance et son appel de loyer. Aucun avis ni quittance documentaire : leurs PDF ne sont
 * pas repris et ne se régénèrent pas (ADR 0009). Suppose le contexte d'organisation et la transaction de la correspondance.
 */
final readonly class ImportLegacyReceipt
{
    private const string SOURCE = 'receipts';

    public function __construct(
        private Ledger $livre,
        private LeaseParticipants $participants,
        private PartyDirectory $parties,
        private AllocateLegacyMoney $imputations,
        private RecordAudit $audit,
    ) {}

    /**
     * @param  CarbonImmutable  $appeleLe  date comptable de l'appel
     * @param  bool  $remplace  un avis annulé laisse la période à celui qui l'a remplacé
     */
    public function handle(LegacyImport $import, LegacyRentLease $bail, stdClass $avis, CarbonImmutable $appeleLe, bool $remplace): ?string
    {
        $legacyId = (int) $avis->id;
        $devise = $bail->currency->getCode();
        $total = LegacyAmounts::convert($avis->total, $devise);
        $charges = LegacyAmounts::convert($avis->charges ?? 0, $devise);
        $loyer = LegacyAmounts::convert($avis->rent ?? 0, $devise);

        if ($total === null || $charges === null || $loyer === null || $total->minor <= 0 || $charges->minor < 0) {
            return $import->reject(self::SOURCE, $legacyId, 'installment', 'Avis à montant nul, négatif ou illisible.');
        }

        $debut = LegacyRentValues::date($avis->month_start);

        if ($debut === null) {
            return $import->reject(self::SOURCE, $legacyId, 'installment', 'Avis sans période.');
        }

        $anomalies = [];
        $fin = LegacyRentValues::date($avis->month_end);

        if ($fin === null || $fin < $debut) {
            $fin = CarbonImmutable::parse($debut)->endOfMonth()->toDateString();
            $anomalies[] = 'Fin de période absente ou antérieure au début : fin du mois retenue.';
        }

        $ouverture = (bool) $avis->is_opening_balance || $avis->month === 'MIGRATION';
        $annule = $avis->cancelled_at !== null;
        $genres = match (true) {
            $ouverture, $annule && $remplace => [InstallmentKind::Adjustment],
            default => [InstallmentKind::Periodic, InstallmentKind::Adjustment],
        };
        $place = $this->slot($bail->lease->id, $debut, $fin, $genres);

        if ($place === null) {
            return $import->reject(self::SOURCE, $legacyId, 'installment', 'Période déjà occupée par d\'autres avis.');
        }

        [$genre, $debutRetenu] = $place;

        if ($debutRetenu !== $debut) {
            $anomalies[] = 'Plusieurs avis sur la même période : début de période décalé pour les distinguer.';
        } elseif ($genre === InstallmentKind::Adjustment && ! $ouverture && ! $annule) {
            $anomalies[] = 'Deuxième avis sur la même période : repris en échéance de régularisation.';
        }

        if ($total->rounded || $charges->rounded || $loyer->rounded) {
            $anomalies[] = 'Montant à décimales arrondi à la précision de la devise.';
        }

        $partCharges = $ouverture || $charges->minor > $total->minor ? 0 : $charges->minor;
        $partLoyer = $total->minor - $partCharges;

        if (! $ouverture && $loyer->minor + $charges->minor !== $total->minor) {
            $anomalies[] = 'Total de l\'avis différent de loyer + charges : le total fait foi, l\'écart est porté sur le loyer.';
        }

        $echeance = LegacyRentValues::date($avis->due_date);

        if ($echeance === null) {
            $echeance = $debut;
            $anomalies[] = 'Date d\'échéance absente : début de période retenu.';
        }

        $creeLe = LegacyRentValues::moment($avis->created_at) ?? CarbonImmutable::parse($debut);
        $id = (string) Str::uuid7($creeLe);
        $partie = $this->party($import, $bail, $avis, $debut);
        $lot = $bail->lease->units[0]->unitId ?? null;
        $dates = [
            'created_at' => $creeLe->format('Y-m-d H:i:s.u'),
            'updated_at' => (LegacyRentValues::moment($avis->updated_at) ?? $creeLe)->format('Y-m-d H:i:s.u'),
        ];

        DB::table('installments')->insert([
            'id' => $id,
            'organization_id' => $bail->organizationId,
            'lease_id' => $bail->lease->id,
            'kind' => $genre->value,
            'party_id' => $partie,
            'unit_id' => $lot,
            'period_start' => $debutRetenu,
            'period_end' => $fin,
            'due_date' => $echeance,
            'status' => ($annule ? InstallmentStatus::Cancelled : InstallmentStatus::Issued)->value,
            'currency' => $devise,
            'rent_amount' => $partLoyer,
            'charges_amount' => $partCharges,
            'vat_amount' => 0,
            'total_amount' => $total->minor,
            'issued_on' => $annule ? null : $appeleLe->toDateString(),
            'cancelled_on' => $annule ? (LegacyRentValues::date($avis->cancelled_at) ?? $creeLe->toDateString()) : null,
            'cancellation_reason' => $annule ? (LegacyRentValues::text($avis->cancellation_reason, 255) ?? 'Annulé dans l\'ancienne application.') : null,
            'overdue_notified_at' => $echeance < now()->toDateString() ? now()->format('Y-m-d H:i:s.u') : null,
            ...$dates,
        ]);

        $this->lines($bail, $id, $ouverture, $partLoyer, $partCharges, $debutRetenu, $fin, $dates);

        if (! $annule) {
            $this->call($bail, $id, $avis, $appeleLe);
        }

        $this->audit->handle('rent.installment.imported', subject: Installment::query()->findOrFail($id), metadata: ['legacy_id' => $legacyId]);

        foreach ($anomalies as $anomalie) {
            $import->anomaly(self::SOURCE, $legacyId, $anomalie);
        }

        return $id;
    }

    private function call(LegacyRentLease $bail, string $id, stdClass $avis, CarbonImmutable $date): void
    {
        $echeance = Installment::query()->findOrFail($id);
        $analytique = [$echeance->lease_id, $echeance->party_id, $echeance->unit_id];
        $lignes = [LineData::debit(AccountRole::TenantReceivable, $echeance->total_amount, ...$analytique, itemType: ItemType::Installment, itemId: $id)];

        foreach ([[AccountRole::RentRevenue, $echeance->rent_amount], [AccountRole::ChargesRecovered, $echeance->charges_amount]] as [$compte, $montant]) {
            if ($montant->isPositive()) {
                $lignes[] = LineData::credit($compte, $montant, ...$analytique);
            }
        }

        $reference = LegacyRentValues::text($avis->reference, 80) ?? (string) $avis->id;
        $ecriture = $this->livre->post(new EntryData(
            Journal::Rent,
            $date,
            "Reprise de l'avis {$reference} du bail {$bail->lease->reference}",
            SourceType::Installment,
            $id,
            "legacy:receipt:{$avis->id}",
            $lignes,
            OnClosedPeriod::RollForward,
        ));

        DB::table('installments')->where('id', $id)->update(['ledger_entry_id' => $ecriture->id]);
        $this->imputations->advances($echeance, (int) $avis->id, $date);
    }

    /**
     * @param  list<InstallmentKind>  $genres
     * @return array{InstallmentKind, string}|null
     */
    private function slot(string $leaseId, string $debut, string $fin, array $genres): ?array
    {
        $libre = fn (InstallmentKind $genre, string $jour): bool => ! Installment::query()
            ->where('lease_id', $leaseId)->where('kind', $genre->value)->whereDate('period_start', $jour)->exists();

        foreach ($genres as $genre) {
            if ($libre($genre, $debut)) {
                return [$genre, $debut];
            }
        }

        for ($jour = CarbonImmutable::parse($debut)->addDay(); $jour->toDateString() <= $fin; $jour = $jour->addDay()) {
            if ($libre(InstallmentKind::Adjustment, $jour->toDateString())) {
                return [InstallmentKind::Adjustment, $jour->toDateString()];
            }
        }

        return null;
    }

    private function party(LegacyImport $import, LegacyRentLease $bail, stdClass $avis, string $debut): ?string
    {
        $identifiant = $avis->generated_for === null ? null : $import->find('tenants', (int) $avis->generated_for, 'party');

        if ($identifiant !== null) {
            try {
                return $this->parties->find($identifiant)->id;
            } catch (ApiProblem $probleme) {
                if ($probleme->problemCode !== 'party_not_found') {
                    throw $probleme;
                }
            }
        }

        $import->anomaly(self::SOURCE, (int) $avis->id, 'Destinataire de l\'avis non repris : le locataire du bail est retenu.');
        $date = CarbonImmutable::parse(max($bail->lease->startsOn, $debut));

        return $this->participants->tenantsAt($bail->lease->id, $date)[0]->partyId
            ?? $this->participants->tenantsAt($bail->lease->id, CarbonImmutable::parse($bail->lease->startsOn))[0]->partyId
            ?? null;
    }

    /**
     * @param  array<string, string>  $dates
     */
    private function lines(LegacyRentLease $bail, string $id, bool $ouverture, int $loyer, int $charges, string $debut, string $fin, array $dates): void
    {
        $jours = (int) CarbonImmutable::parse($debut)->diffInDays(CarbonImmutable::parse($fin)) + 1;
        $postes = $ouverture
            ? [['legacy_opening', LineSemantic::Rent, 'Solde repris de l\'ancienne application', $loyer]]
            : [['rent', LineSemantic::Rent, 'Loyer', $loyer], ['charges_provision', LineSemantic::ChargesProvision, 'Provision sur charges', $charges]];
        $position = 0;

        foreach ($postes as [$cle, $sens, $libelle, $montant]) {
            if ($montant === 0) {
                continue;
            }

            DB::table('installment_lines')->insert([
                'id' => (string) Str::uuid7(CarbonImmutable::parse($dates['created_at'])),
                'organization_id' => $bail->organizationId,
                'installment_id' => $id,
                'position' => ++$position,
                'component_key' => $cle,
                'semantic' => $sens->value,
                'label' => $libelle,
                'from_date' => $debut,
                'to_date' => $fin,
                'days' => $jours,
                'month_days' => max($jours, CarbonImmutable::parse($debut)->daysInMonth),
                'currency' => $bail->currency->getCode(),
                'monthly_amount' => $montant,
                'amount' => $montant,
                'vat_bp' => 0,
                'vat_amount' => 0,
                ...$dates,
            ]);
        }
    }
}
