<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Data\CatalogEntryData;
use App\Modules\Inspections\Enums\CatalogKind;
use App\Modules\Inspections\Queries\InspectionCatalogs;
use App\Modules\Inspections\Support\InspectionCatalog;
use App\Shared\Audit\RecordAudit;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

final readonly class UpdateCatalogEntry
{
    public function __construct(
        private InspectionCatalogs $catalogues,
        private RecordAudit $audit,
    ) {}

    /**
     * Les éléments déjà saisis portent leur libellé en texte : renommer une suggestion ne les touche pas.
     *
     * @param  array{name?: string, floor?: int}  $changements
     */
    public function handle(User $user, CatalogKind $kind, string $id, array $changements): CatalogEntryData
    {
        try {
            return DB::transaction(function () use ($user, $kind, $id, $changements): CatalogEntryData {
                $entree = $this->catalogues->custom($kind, $id);

                if (isset($changements['name'])) {
                    if ($this->catalogues->nameTaken($kind, $changements['name'], $entree->id)) {
                        throw CreateCatalogEntry::doublon();
                    }

                    $entree->forceFill(['name' => $changements['name'], 'name_key' => InspectionCatalog::key($changements['name'])]);
                }

                if (isset($changements['floor'])) {
                    $entree->forceFill(['floor' => $changements['floor']]);
                }

                $entree->save();
                $this->audit->handle('inspections.catalog.updated', $user->id, ['kind' => $kind->value, 'fields' => array_keys($changements)], $entree);

                return InspectionCatalogs::data($entree);
            });
        } catch (UniqueConstraintViolationException) {
            throw CreateCatalogEntry::doublon();
        }
    }
}
