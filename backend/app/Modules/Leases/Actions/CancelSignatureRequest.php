<?php

declare(strict_types=1);

namespace App\Modules\Leases\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Data\ProofContext;
use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Enums\SignatureEventKind;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Modules\Leases\Support\SignatureJournal;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class CancelSignatureRequest
{
    public function __construct(
        private SignatureJournal $journal,
        private RecordAudit $audit,
    ) {}

    /**
     * Rejouable : une demande déjà annulée se renvoie telle quelle. Une demande signée ou refusée ne s'annule pas.
     */
    public function handle(LeaseSignatureRequest $demande, User $auteur, ProofContext $contexte): LeaseSignatureRequest
    {
        return DB::transaction(function () use ($demande, $auteur, $contexte): LeaseSignatureRequest {
            $verrouillee = LeaseSignatureRequest::query()->whereKey($demande->id)->lockForUpdate()->firstOrFail();

            if ($verrouillee->status === SignatureRequestStatus::Cancelled) {
                return $verrouillee;
            }

            if ($verrouillee->status !== SignatureRequestStatus::Pending) {
                throw ErrorCode::SignatureClosed->problem();
            }

            $verrouillee->forceFill(['status' => SignatureRequestStatus::Cancelled, 'closed_at' => now()])->save();
            $this->journal->record($verrouillee, SignatureEventKind::Cancelled, $auteur->id, $contexte, $verrouillee->document_sha256);
            $this->audit->handle('leases.signature_request.cancelled', $auteur->id, [], $verrouillee);

            return $verrouillee;
        });
    }
}
