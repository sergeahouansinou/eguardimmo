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
use App\Modules\Rent\Enums\PaymentMethod;
use App\Modules\Rent\Enums\PaymentStatus;
use App\Modules\Rent\Models\Installment;
use App\Modules\Rent\Models\Payment;
use App\Modules\Rent\Support\Settlement;
use App\Shared\Audit\RecordAudit;
use App\Shared\Legacy\LegacyImport;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Money\Money;
use stdClass;

/**
 * Un ancien paiement de loyer : imputé sur son avis, puis sur les échéances les plus anciennes ; le surplus reste une
 * avance du bail. Suppose le contexte d'organisation et la transaction de la correspondance.
 */
final readonly class ImportLegacyPayment
{
    private const string SOURCE = 'payments';

    public const array DEPOSIT_REASONS = ['INITIAL_DEPOSIT', 'DEPOSIT_REFUND'];

    public function __construct(
        private Ledger $livre,
        private LeaseParticipants $participants,
        private Settlement $reglement,
        private AllocateLegacyMoney $imputations,
        private RecordAudit $audit,
    ) {}

    /**
     * @param  ?stdClass  $avis  ancien avis lié au paiement
     */
    public function handle(LegacyImport $import, LegacyRentLease $bail, stdClass $paiement, ?stdClass $avis): ?string
    {
        $legacyId = (int) $paiement->id;
        $motif = $paiement->payment_reason_id === null ? null : $import->source('payment_reasons')->where('id', $paiement->payment_reason_id)->value('code');

        if (in_array($motif, self::DEPOSIT_REASONS, true)) {
            return $import->reject(self::SOURCE, $legacyId, 'payment', 'Mouvement de dépôt de garantie : non repris avec les loyers.');
        }

        $montant = LegacyAmounts::convert($paiement->amount, $bail->currency->getCode());

        if ($montant === null || $montant->minor <= 0) {
            return $import->reject(self::SOURCE, $legacyId, 'payment', 'Paiement à montant nul, négatif ou illisible.');
        }

        $anomalies = $montant->rounded ? ['Montant à décimales arrondi à la précision de la devise.'] : [];
        $creeLe = LegacyRentValues::moment($paiement->created_at);
        $recuLe = LegacyRentValues::date($paiement->payment_date);

        if ($recuLe === null) {
            $recuLe = $creeLe?->toDateString();

            if ($recuLe === null) {
                return $import->reject(self::SOURCE, $legacyId, 'payment', 'Paiement sans date.');
            }

            $anomalies[] = 'Date de paiement absente : date de saisie retenue.';
        }

        $creeLe ??= CarbonImmutable::parse($recuLe);
        $annulation = match (true) {
            $paiement->deleted_at !== null => [LegacyRentValues::date($paiement->deleted_at) ?? $recuLe, 'Paiement supprimé dans l\'ancienne application.'],
            $avis !== null && $avis->cancelled_at !== null => [LegacyRentValues::date($avis->cancelled_at) ?? $recuLe, 'Avis d\'origine annulé dans l\'ancienne application.'],
            default => null,
        };

        if ($annulation !== null && $paiement->deleted_at === null) {
            $anomalies[] = 'Paiement actif rattaché à un avis annulé : repris annulé, comme l\'ignorait l\'ancien solde.';
        }

        $libelle = $this->methodLabel($import, $paiement);
        ['method' => $moyen, 'exact' => $exact] = LegacyPaymentMethod::of($libelle);
        $note = LegacyRentValues::text($paiement->note, 500);

        if (! $exact) {
            $anomalies[] = 'Moyen de paiement sans équivalent : repris au plus proche, libellé d\'origine conservé dans la note.';
            $note = mb_substr(trim('Moyen de paiement d\'origine : '.($libelle ?? 'non renseigné').". {$note}"), 0, 500);
        }

        $id = (string) Str::uuid7($creeLe);
        $reference = LegacyRentValues::text($paiement->reference, 120);
        $partie = $this->participants->tenantsAt($bail->lease->id, CarbonImmutable::parse(max($bail->lease->startsOn, $recuLe)))[0]->partyId
            ?? $this->participants->tenantsAt($bail->lease->id, CarbonImmutable::parse($bail->lease->startsOn))[0]->partyId
            ?? null;

        DB::table('rent_payments')->insert([
            'id' => $id,
            'organization_id' => $bail->organizationId,
            'lease_id' => $bail->lease->id,
            'party_id' => $partie,
            'status' => ($annulation === null ? PaymentStatus::Recorded : PaymentStatus::Cancelled)->value,
            'method' => $moyen->value,
            'amount' => $montant->minor,
            'currency' => $bail->currency->getCode(),
            'received_on' => $recuLe,
            'reference' => $reference,
            'note' => $note,
            'idempotency_key' => "legacy:payment:{$legacyId}",
            'fingerprint' => hash('sha256', (string) json_encode([
                $bail->lease->id, $montant->minor, $bail->currency->getCode(), $moyen->value, $recuLe, $reference, $note,
            ], JSON_THROW_ON_ERROR)),
            'cancelled_on' => $annulation[0] ?? null,
            'cancellation_reason' => $annulation[1] ?? null,
            'recorded_by_user_id' => $paiement->added_by === null ? null : $import->find('users', (int) $paiement->added_by, 'user'),
            'created_at' => $creeLe->format('Y-m-d H:i:s.u'),
            'updated_at' => (LegacyRentValues::moment($paiement->updated_at) ?? $creeLe)->format('Y-m-d H:i:s.u'),
        ]);

        if ($annulation === null) {
            $lie = $avis === null ? null : $import->find('receipts', (int) $avis->id, 'installment');

            if ($paiement->receipt_id === null) {
                $anomalies[] = 'Paiement sans avis : imputé sur les échéances les plus anciennes, le surplus en avance.';
            } elseif ($lie === null) {
                $anomalies[] = 'Avis lié non repris : paiement imputé sur les échéances les plus anciennes, le surplus en avance.';
            }

            if ($this->collect($bail, $id, $moyen, new Money($montant->minor, $bail->currency), $partie, $lie, CarbonImmutable::parse($recuLe), $legacyId)) {
                $anomalies[] = 'Trop-perçu : surplus conservé en avance sur le bail.';
            }
        }

        $this->audit->handle('rent.payment.imported', subject: Payment::query()->findOrFail($id), metadata: ['legacy_id' => $legacyId]);

        foreach ($anomalies as $anomalie) {
            $import->anomaly(self::SOURCE, $legacyId, $anomalie);
        }

        return $id;
    }

    /**
     * @return bool vrai quand une part reste en avance
     */
    private function collect(LegacyRentLease $bail, string $paymentId, PaymentMethod $moyen, Money $montant, ?string $partie, ?string $lie, CarbonImmutable $date, int $legacyId): bool
    {
        $ouvertes = $this->reglement->lockedOpen($bail->lease->id);
        usort($ouvertes, fn (Installment $a, Installment $b): int => ($b->id === $lie) <=> ($a->id === $lie));
        $restes = $this->reglement->outstanding($ouvertes);
        $reste = $montant;
        $parts = [];

        foreach ($ouvertes as $echeance) {
            $du = $restes[$echeance->id];

            if ($reste->isPositive() && $du->isPositive()) {
                $part = $reste->lessThan($du) ? $reste : $du;
                $parts[] = ['installment' => $echeance, 'amount' => $part, 'due' => $du];
                $reste = $reste->subtract($part);
            }
        }

        $lignes = [LineData::debit($moyen === PaymentMethod::Cash ? AccountRole::Cash : AccountRole::Bank, $montant, $bail->lease->id, $partie)];

        foreach ($parts as ['installment' => $echeance, 'amount' => $part]) {
            $lignes[] = LineData::credit(AccountRole::TenantReceivable, $part, $bail->lease->id, $echeance->party_id ?? $partie, $echeance->unit_id, ItemType::Installment, $echeance->id);
        }

        if ($reste->isPositive()) {
            $lignes[] = LineData::credit(AccountRole::TenantReceivable, $reste, $bail->lease->id, $partie);
        }

        $ecriture = $this->livre->post(new EntryData(
            Journal::Bank,
            $date,
            "Reprise de l'encaissement {$legacyId} du bail {$bail->lease->reference}",
            SourceType::Payment,
            $paymentId,
            "legacy:payment:{$legacyId}",
            $lignes,
            OnClosedPeriod::RollForward,
        ));

        DB::table('rent_payments')->where('id', $paymentId)->update(['ledger_entry_id' => $ecriture->id]);

        foreach ($parts as ['installment' => $echeance, 'amount' => $part, 'due' => $du]) {
            $this->imputations->record($paymentId, $echeance, $part, $du, $ecriture->id, $date);
        }

        return $reste->isPositive();
    }

    private function methodLabel(LegacyImport $import, stdClass $paiement): ?string
    {
        if ($paiement->payment_method_id === null) {
            return null;
        }

        $brut = $import->source('payment_methods')->where('id', $paiement->payment_method_id)->value('libelle');
        $libelles = is_string($brut) ? json_decode($brut, true) : null;

        return LegacyRentValues::text(is_array($libelles) ? ($libelles['fr'] ?? null) : $brut, 80);
    }
}
