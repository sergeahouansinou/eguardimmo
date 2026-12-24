<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Enums\CatalogKind;
use App\Modules\Inspections\Queries\InspectionCatalogs;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class DeleteCatalogEntry
{
    public function __construct(
        private InspectionCatalogs $catalogues,
        private RecordAudit $audit,
    ) {}

    /**
     * Seule la suggestion disparaît : les éléments déjà saisis gardent leur libellé.
     */
    public function handle(User $user, CatalogKind $kind, string $id): void
    {
        DB::transaction(function () use ($user, $kind, $id): void {
            $entree = $this->catalogues->custom($kind, $id);
            $entree->delete();
            $this->audit->handle('inspections.catalog.deleted', $user->id, ['kind' => $kind->value], $entree);
        });
    }
}
