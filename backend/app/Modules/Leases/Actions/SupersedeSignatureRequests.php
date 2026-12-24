<?php

declare(strict_types=1);

namespace App\Modules\Leases\Actions;

use App\Modules\Leases\Enums\SignatureEventKind;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Models\Lease;
use App\Modules\Leases\Queries\SignatureRequests;
use App\Modules\Leases\Support\SignatureJournal;
use App\Shared\Tenancy\CurrentOrganization;

final readonly class SupersedeSignatureRequests
{
    public function __construct(
        private SignatureJournal $journal,
        private SignatureRequests $demandes,
        private CurrentOrganization $contexte,
    ) {}

    /**
     * Un bail modifié, signé, annulé ou archivé n'est plus celui que le locataire a reçu : ses parcours ouverts sont remplacés.
     * À appeler dans la transaction qui écrit le bail. Une demande déjà signée ou refusée reste telle quelle (preuve).
     */
    public function handle(Lease $bail): void
    {
        $ouvertes = $this->demandes->pendingOfLease($bail->organization_id, $bail->id);

        if ($ouvertes->isEmpty()) {
            return;
        }

        $this->contexte->run($bail->organization_id, function () use ($ouvertes, $bail): void {
            foreach ($ouvertes as $demande) {
                $demande->forceFill(['status' => SignatureRequestStatus::Superseded, 'closed_at' => now()])->save();
                $this->journal->record($demande, SignatureEventKind::Superseded, null, null, $demande->document_sha256, ['lease_lock_version' => $bail->lock_version, 'lease_status' => $bail->status->value]);
            }
        });
    }
}
