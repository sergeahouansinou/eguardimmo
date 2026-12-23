<?php

declare(strict_types=1);

namespace App\Modules\Leases\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Data\ProofContext;
use App\Modules\Leases\Enums\SignatureEventKind;
use App\Modules\Leases\Enums\SignatureRefusalReason;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Events\LeaseSignatureRefused;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Modules\Leases\Queries\Leases;
use App\Modules\Leases\Support\SignatureJournal;
use App\Modules\Leases\Support\SignatureOpenness;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;

final readonly class RefuseLeaseSignature
{
    public function __construct(
        private Leases $baux,
        private SignatureJournal $journal,
        private SignatureOpenness $ouverture,
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    /**
     * Le refus laisse le bail en brouillon. Seul le motif (liste fermée) entre au journal ; la précision libre reste chiffrée sur la demande.
     */
    public function handle(User $user, LeaseSignatureRequest $demande, SignatureRefusalReason $motif, ?string $precision, ProofContext $contexte): LeaseSignatureRequest
    {
        $refus = null;

        $refusee = $this->contexte->run($demande->organization_id, function () use ($user, $demande, $motif, $precision, $contexte, &$refus): LeaseSignatureRequest {
            return DB::transaction(function () use ($user, $demande, $motif, $precision, $contexte, &$refus): LeaseSignatureRequest {
                $bail = $this->baux->locked($demande->lease_id);
                $verrouillee = LeaseSignatureRequest::query()->whereKey($demande->id)->lockForUpdate()->firstOrFail();
                $refus = $this->ouverture->verify($bail, $verrouillee);

                if ($refus !== null) {
                    return $verrouillee;
                }

                $verrouillee->forceFill([
                    'status' => SignatureRequestStatus::Refused,
                    'refused_at' => now(),
                    'refusal_reason' => $motif,
                    'refusal_note' => $precision,
                    'closed_at' => now(),
                ])->save();

                $this->journal->record($verrouillee, SignatureEventKind::Refused, $user->id, $contexte, $verrouillee->document_sha256, ['reason' => $motif->value]);
                $this->audit->handle('leases.signature_request.refused', $user->id, ['reason' => $motif->value], $verrouillee);
                LeaseSignatureRefused::dispatch($verrouillee->id, $verrouillee->lease_id, $verrouillee->organization_id, $verrouillee->party_id);

                return $verrouillee;
            });
        });

        if ($refus !== null) {
            throw $refus->problem();
        }

        return $refusee;
    }
}
