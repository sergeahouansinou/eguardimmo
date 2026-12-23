<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Enums\OwnershipTransferEventKind;
use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Modules\Organizations\Events\OwnershipTransferClosed;
use App\Modules\Organizations\Models\OrganizationOwnershipTransfer;
use App\Modules\Organizations\Support\OwnershipTransferJournal;
use App\Shared\Audit\RecordAudit;

/**
 * Clôture d'un transfert, à appeler dans la transaction de l'appelant avec le transfert verrouillé et en attente.
 */
final readonly class CloseOwnershipTransfer
{
    public function __construct(private OwnershipTransferJournal $journal, private RecordAudit $audit) {}

    public function handle(OrganizationOwnershipTransfer $transfert, OwnershipTransferStatus $issue, ?string $acteur, ?string $motifRefus = null): void
    {
        $transfert->forceFill([
            'status' => $issue,
            'responded_at' => now(),
            'refusal_reason' => $motifRefus,
        ])->save();

        $this->journal->record($transfert, OwnershipTransferEventKind::from($issue->value), $acteur);
        $this->audit->handle("organizations.ownership_transfer.{$issue->value}", actorId: $acteur, metadata: ['transfer_id' => $transfert->id, 'automatic' => $acteur === null], subject: $transfert);

        OwnershipTransferClosed::dispatch($transfert->id, $transfert->organization_id, $transfert->from_user_id, $transfert->to_user_id, $issue);
    }
}
