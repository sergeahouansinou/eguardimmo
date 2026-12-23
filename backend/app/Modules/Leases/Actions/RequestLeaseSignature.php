<?php

declare(strict_types=1);

namespace App\Modules\Leases\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Data\ProofContext;
use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Enums\SignatureEventKind;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Events\LeaseSignatureRequested;
use App\Modules\Leases\Models\Lease;
use App\Modules\Leases\Models\LeaseParty;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Modules\Leases\Queries\LeaseDetails;
use App\Modules\Leases\Queries\Leases;
use App\Modules\Leases\Support\LeaseView;
use App\Modules\Leases\Support\SignatureDocuments;
use App\Modules\Leases\Support\SignatureFacts;
use App\Modules\Leases\Support\SignatureJournal;
use App\Modules\Parties\PublicApi\PartyLinks;
use App\Shared\Audit\RecordAudit;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

final readonly class RequestLeaseSignature
{
    public function __construct(
        private Leases $baux,
        private LeaseDetails $details,
        private PartyLinks $liens,
        private SignatureDocuments $documents,
        private SignatureFacts $faits,
        private SignatureJournal $journal,
        private RecordAudit $audit,
    ) {}

    /**
     * Fige le document et crée le parcours dans une seule transaction : si le document ne peut pas être produit, rien n'est écrit.
     * Le bail reste brouillon : la signature du locataire ne remplace pas `SignLease`, que l'agence appelle ensuite.
     */
    public function handle(Lease $lease, User $auteur, string $partyId, ProofContext $contexte): LeaseSignatureRequest
    {
        try {
            return DB::transaction(function () use ($lease, $auteur, $partyId, $contexte): LeaseSignatureRequest {
                $bail = $this->baux->locked($lease->id);

                if ($bail->status !== LeaseStatus::Draft || $bail->archived_at !== null) {
                    throw ErrorCode::SignatureNotAllowed->problem();
                }

                $vue = $this->details->get($bail->id);
                $this->assertReady($vue, $partyId);
                $signataire = $this->liens->accountsOf([$partyId])[$partyId] ?? throw ErrorCode::SignatureSignerUnreachable->problem();

                if (LeaseSignatureRequest::query()->where('lease_id', $bail->id)->where('party_id', $partyId)->where('status', SignatureRequestStatus::Pending->value)->exists()) {
                    throw ErrorCode::SignatureRequestExists->problem();
                }

                $figee = $this->documents->freeze($bail, $vue);
                $demande = LeaseSignatureRequest::query()->create([
                    'lease_id' => $bail->id,
                    'party_id' => $partyId,
                    'signer_user_id' => $signataire,
                    'status' => SignatureRequestStatus::Pending,
                    'lease_lock_version' => $bail->lock_version,
                    'document_file_id' => $figee['file']->id,
                    'document_name' => mb_substr($figee['file']->displayName, 0, 120),
                    'document_sha256' => $figee['file']->sha256,
                    'document_size' => $figee['file']->sizeBytes,
                    'document_pages' => $figee['pages'],
                    'facts' => $this->faits->of($vue, $partyId),
                    'sent_by_user_id' => $auteur->id,
                    'expires_at' => now()->addDays((int) config('leases.signature.validity_days')),
                ]);

                $this->journal->record($demande, SignatureEventKind::Sent, $auteur->id, $contexte, $demande->document_sha256, ['lease_lock_version' => $bail->lock_version]);
                $this->audit->handle('leases.signature_request.sent', $auteur->id, [], $demande);
                LeaseSignatureRequested::dispatch($demande->id, $bail->id, $bail->organization_id, $partyId);

                return $demande;
            });
        } catch (UniqueConstraintViolationException) {
            throw ErrorCode::SignatureRequestExists->problem();
        }
    }

    private function assertReady(LeaseView $vue, string $partyId): void
    {
        $tenant = array_filter($vue->parties, fn (LeaseParty $ligne): bool => $ligne->party_id === $partyId && $ligne->role === LeasePartyRole::Tenant && $ligne->valid_to === null);

        if ($tenant === [] || (isset($vue->partyData[$partyId]) && $vue->partyData[$partyId]->isAnonymized)) {
            throw ErrorCode::SignatureNotAllowed->problem('Cette fiche n\'est pas un locataire en cours de ce bail.');
        }

        $loyer = array_filter($vue->terms, fn ($terme): bool => ($vue->components[$terme->component_term_id] ?? null)?->semanticKey === 'rent');

        if ($vue->mainUnit() === null || $loyer === []) {
            throw ErrorCode::SignatureNotAllowed->problem('Le bail doit avoir un lot principal et un loyer en vigueur avant d\'être envoyé à la signature.');
        }
    }
}
