<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Listeners;

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Organizations\Enums\ApplicationStatus;
use App\Modules\Organizations\Models\OrganizationApplication;
use App\Modules\Organizations\Models\OrganizationApplicationFile;
use App\Modules\Organizations\Support\ApplicationFiles;
use App\Shared\Audit\RecordAudit;
use Illuminate\Contracts\Queue\ShouldQueue;

/**
 * Pièce d'identité, photo, logo et Kbis sont des données personnelles : elles partent avec le compte. Une demande non
 * tranchée n'a plus d'objet ; une demande approuvée garde ses mentions d'entreprise, que l'organisation créée a reprises.
 */
final class PurgeApplicationsOfDeletedAccount implements ShouldQueue
{
    public int $tries = 5;

    public function __construct(private readonly ApplicationFiles $fichiers, private readonly RecordAudit $audit) {}

    public function handle(AccountDeleted $evenement): void
    {
        foreach (OrganizationApplication::query()->where('user_id', $evenement->userId)->get() as $demande) {
            $pieces = OrganizationApplicationFile::query()->where('application_id', $demande->id)->get();
            $chemins = array_values($pieces->map(fn (OrganizationApplicationFile $piece): string => $piece->path)->all());
            OrganizationApplicationFile::query()->where('application_id', $demande->id)->delete();

            if ($demande->status !== ApplicationStatus::Approved) {
                $demande->delete();
            }

            $this->fichiers->discard($chemins);
            $this->audit->handle('organizations.application.purged', $evenement->userId, ['reason' => 'account_deleted', 'files' => count($chemins)]);
        }
    }
}
