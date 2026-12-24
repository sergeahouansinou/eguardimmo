<?php

declare(strict_types=1);

namespace App\Modules\Leases\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Data\ProofContext;
use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Enums\SignatureEventKind;
use App\Modules\Leases\Enums\SignatureKind;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Events\LeaseSignatureSigned;
use App\Modules\Leases\Models\LeaseSignatureEvent;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Modules\Leases\Queries\Leases;
use App\Modules\Leases\Support\SignatureDocuments;
use App\Modules\Leases\Support\SignatureJournal;
use App\Modules\Leases\Support\SignatureOpenness;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;

final readonly class SignLeaseAsTenant
{
    public function __construct(
        private Leases $baux,
        private PartyDirectory $parties,
        private SignatureDocuments $documents,
        private SignatureJournal $journal,
        private SignatureOpenness $ouverture,
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    /**
     * Le bail se verrouille avant la demande, comme dans toute écriture du bail. Le nom signé est le nom figé à l'envoi (celui que le
     * locataire a vu) : si la fiche a été renommée depuis, la demande est remplacée. La signature exige une consultation du document par
     * ce compte (événement `viewed`). Une demande expirée ou périmée est close avant d'être refusée : l'état écrit survit au refus.
     */
    public function handle(User $user, LeaseSignatureRequest $demande, string $empreinteVue, SignatureKind $genre, ProofContext $contexte): LeaseSignatureRequest
    {
        $refus = null;

        $signee = $this->contexte->run($demande->organization_id, function () use ($user, $demande, $empreinteVue, $genre, $contexte, &$refus): LeaseSignatureRequest {
            return DB::transaction(function () use ($user, $demande, $empreinteVue, $genre, $contexte, &$refus): LeaseSignatureRequest {
                $bail = $this->baux->locked($demande->lease_id);
                $verrouillee = LeaseSignatureRequest::query()->whereKey($demande->id)->lockForUpdate()->firstOrFail();

                $refus = $this->ouverture->verify($bail, $verrouillee);

                if ($refus !== null) {
                    return $verrouillee;
                }

                if (! hash_equals($verrouillee->document_sha256, $empreinteVue)) {
                    $refus = ErrorCode::SignatureDocumentMismatch;

                    return $verrouillee;
                }

                $this->documents->verified($verrouillee->document_file_id, $verrouillee->document_sha256);

                if (! LeaseSignatureEvent::query()->where('signature_request_id', $verrouillee->id)->where('kind', SignatureEventKind::Viewed->value)->where('actor_user_id', $user->id)->exists()) {
                    $refus = ErrorCode::SignatureNotViewed;

                    return $verrouillee;
                }

                $nom = (string) ($verrouillee->facts['tenant_name'] ?? '');

                if ($nom === '' || $this->parties->find($verrouillee->party_id)->displayName !== $nom) {
                    $this->ouverture->close($verrouillee, SignatureRequestStatus::Superseded, SignatureEventKind::Superseded);
                    $refus = ErrorCode::SignatureClosed;

                    return $verrouillee;
                }

                $verrouillee->forceFill([
                    'status' => SignatureRequestStatus::Signed,
                    'signed_at' => now(),
                    'signature_kind' => $genre,
                    'signed_name' => mb_substr($nom, 0, 160),
                    'closed_at' => now(),
                ])->save();

                $this->journal->record($verrouillee, SignatureEventKind::Signed, $user->id, $contexte, $verrouillee->document_sha256, [
                    'signature_kind' => $genre->value,
                    'presented_sha256' => $empreinteVue,
                    'lease_lock_version' => $verrouillee->lease_lock_version,
                ]);
                $this->audit->handle('leases.signature_request.signed', $user->id, ['signature_kind' => $genre->value], $verrouillee);
                LeaseSignatureSigned::dispatch($verrouillee->id, $verrouillee->lease_id, $verrouillee->organization_id, $verrouillee->party_id);

                return $verrouillee;
            });
        });

        if ($refus !== null) {
            throw $refus->problem();
        }

        return $signee;
    }
}
