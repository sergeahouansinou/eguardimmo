<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Actions;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Data\NewIssuedDocumentData;
use App\Modules\Documents\Enums\IssuedDocumentType;
use App\Modules\Documents\PublicApi\IssuedDocuments;
use App\Modules\Leases\Data\LeaseData;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Reporting\Data\NewAttestationData;
use App\Modules\Reporting\Enums\AttestationType;
use App\Modules\Reporting\Enums\ErrorCode;
use App\Modules\Reporting\Models\LeaseAttestation;
use App\Modules\Reporting\Support\Attestations\AttestationHtml;
use App\Modules\Reporting\Support\Attestations\AttestationSnapshot;
use App\Modules\Reporting\Support\Attestations\RentPaid;
use App\Modules\Reporting\Support\Own\AttestationNumbers;
use App\Modules\Reporting\Support\PdfRenderer;
use App\Shared\Audit\RecordAudit;
use Carbon\CarbonImmutable;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use LogicException;

final readonly class IssueAttestation
{
    public function __construct(
        private LeaseDirectory $baux,
        private RentPaid $loyers,
        private AttestationSnapshot $instantanes,
        private AttestationNumbers $numeros,
        private AttestationHtml $html,
        private PdfRenderer $pdf,
        private IssuedDocuments $documents,
        private RecordAudit $audit,
    ) {}

    /**
     * Attestation de loyer (encaissements imputés sur la période) ou de domicile (locataire présent à la date). Numéro continu,
     * PDF stocké et scellé, pièce immuable ; tout échec (dont Gotenberg) annule la transaction : ni numéro ni pièce.
     * Rejouable : la même clé et la même demande renvoient l'attestation déjà émise.
     *
     * @return array{0: LeaseAttestation, 1: bool} l'attestation et vrai si elle est rejouée
     */
    public function handle(NewAttestationData $demande, string $cle, ?string $userId, CarbonImmutable $aujourdhui): array
    {
        $empreinte = $demande->fingerprint();
        $cleStockee = hash('sha256', $cle);
        $existante = LeaseAttestation::query()->where('idempotency_key', $cleStockee)->first();

        if ($existante !== null) {
            return [$this->rejouer($existante, $empreinte), true];
        }

        $bail = $this->baux->find($demande->leaseId);
        $this->assertDemande($bail, $demande, $aujourdhui);

        try {
            return [DB::transaction(fn (): LeaseAttestation => $this->emettre($bail, $demande, $cleStockee, $empreinte, $userId, $aujourdhui)), false];
        } catch (UniqueConstraintViolationException) {
            $concurrente = LeaseAttestation::query()->where('idempotency_key', $cleStockee)->first();

            if ($concurrente === null) {
                throw ErrorCode::AttestationKeyReused->problem();
            }

            return [$this->rejouer($concurrente, $empreinte), true];
        }
    }

    private function emettre(LeaseData $bail, NewAttestationData $demande, string $cle, string $empreinte, ?string $userId, CarbonImmutable $aujourdhui): LeaseAttestation
    {
        $loyer = $demande->type === AttestationType::Rent;
        $payes = null;

        if ($loyer) {
            $payes = $this->loyers->of($bail->id, CarbonImmutable::parse((string) $demande->periodStart), CarbonImmutable::parse((string) $demande->periodEnd), $bail->currency);

            if ($payes->lines === []) {
                throw ErrorCode::AttestationNothingPaid->problem();
            }
        }

        $dates = $loyer ? [(string) $demande->periodStart, (string) $demande->periodEnd] : [(string) $demande->asOf];
        $locataires = $this->instantanes->tenants($bail->id, $dates);

        if ($locataires === []) {
            $locataires = $this->instantanes->tenantsOfLease($bail->id);
        }

        $numero = $this->numeros->next();
        $instantane = [...$this->instantanes->build($bail, $demande, $locataires, $payes, $aujourdhui), 'number' => $numero];
        $contenu = $this->pdf->render($this->html->render($instantane));
        $piece = $this->documents->issue(new NewIssuedDocumentData(
            IssuedDocumentType::Attestation,
            $instantane,
            AttestationSnapshot::TEMPLATE_VERSION,
            FileSource::contents($contenu),
            'attestation-'.($loyer ? 'loyer' : 'domicile')."-{$numero}.pdf",
            new DocumentSubject('lease', $bail->id),
        ));

        if ($piece->number !== $numero) {
            throw new LogicException("Les séquences d'attestation divergent : {$numero} contre {$piece->number}.");
        }

        $attestation = LeaseAttestation::query()->create([
            'lease_id' => $bail->id,
            'type' => $demande->type,
            'period_start' => $demande->periodStart,
            'period_end' => $demande->periodEnd,
            'as_of' => $demande->asOf,
            'number' => $numero,
            'issued_document_id' => $piece->id,
            'stored_file_id' => $piece->file->id,
            'fingerprint' => $piece->fingerprint,
            'snapshot' => $instantane,
            'currency' => $bail->currency,
            'rent_amount' => $payes?->rent,
            'charges_amount' => $payes?->charges,
            'total_amount' => $payes?->total,
            'idempotency_key' => $cle,
            'request_hash' => $empreinte,
            'created_by_user_id' => $userId,
            'issued_at' => CarbonImmutable::now(),
        ]);

        $this->audit->handle('reporting.attestation.issued', subject: $attestation, metadata: [
            'number' => $numero,
            'type' => $demande->type->value,
            'lease_id' => $bail->id,
            'period_start' => $demande->periodStart,
            'period_end' => $demande->periodEnd,
            'as_of' => $demande->asOf,
            'fingerprint' => $piece->fingerprint,
        ]);

        return $attestation;
    }

    private function assertDemande(LeaseData $bail, NewAttestationData $demande, CarbonImmutable $aujourdhui): void
    {
        if ($demande->type === AttestationType::Residence) {
            $this->instantanes->assertResident($bail, (string) $demande->asOf);

            return;
        }

        if ((string) $demande->periodStart < $bail->startsOn || (string) $demande->periodEnd > $aujourdhui->toDateString()) {
            throw ErrorCode::AttestationPeriodInvalid->problem();
        }
    }

    private function rejouer(LeaseAttestation $existante, string $empreinte): LeaseAttestation
    {
        if (! hash_equals($existante->request_hash, $empreinte)) {
            throw ErrorCode::AttestationKeyReused->problem();
        }

        return $existante;
    }
}
