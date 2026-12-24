<?php

declare(strict_types=1);

namespace App\Modules\Leases\Support;

use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Enums\SignatureEventKind;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Models\Lease;
use App\Modules\Leases\Models\LeaseSignatureRequest;

/**
 * Contrôles communs à la signature et au refus, sous le verrou du bail et de la demande : une demande close, échue ou dont le bail a changé
 * ne peut plus être décidée. L'état constaté est écrit avant le refus, pour qu'il survive à l'erreur.
 */
final readonly class SignatureOpenness
{
    public function __construct(private SignatureJournal $journal) {}

    public function verify(Lease $bail, LeaseSignatureRequest $demande): ?ErrorCode
    {
        if ($demande->status !== SignatureRequestStatus::Pending) {
            return ErrorCode::SignatureClosed;
        }

        if ($demande->expires_at->isPast()) {
            $this->close($demande, SignatureRequestStatus::Expired, SignatureEventKind::Expired);

            return ErrorCode::SignatureClosed;
        }

        if ($bail->lock_version !== $demande->lease_lock_version || $bail->status !== LeaseStatus::Draft || $bail->archived_at !== null) {
            $this->close($demande, SignatureRequestStatus::Superseded, SignatureEventKind::Superseded);

            return ErrorCode::SignatureClosed;
        }

        return null;
    }

    public function close(LeaseSignatureRequest $demande, SignatureRequestStatus $statut, SignatureEventKind $genre): void
    {
        $demande->forceFill(['status' => $statut, 'closed_at' => now()])->save();
        $this->journal->record($demande, $genre, null, null, $demande->document_sha256);
    }
}
