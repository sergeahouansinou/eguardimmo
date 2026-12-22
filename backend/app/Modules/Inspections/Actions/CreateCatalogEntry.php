<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Data\CatalogEntryData;
use App\Modules\Inspections\Enums\CatalogKind;
use App\Modules\Inspections\Enums\ErrorCode;
use App\Modules\Inspections\Models\InspectionCatalogEntry;
use App\Modules\Inspections\Queries\InspectionCatalogs;
use App\Modules\Inspections\Support\InspectionCatalog;
use App\Shared\Audit\RecordAudit;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final readonly class CreateCatalogEntry
{
    public const MAX_CUSTOM = 100;

    public function __construct(
        private InspectionCatalogs $catalogues,
        private RecordAudit $audit,
    ) {}

    public function handle(User $user, CatalogKind $kind, string $nom, ?int $etage): CatalogEntryData
    {
        try {
            return DB::transaction(function () use ($user, $kind, $nom, $etage): CatalogEntryData {
                if ($this->catalogues->count() >= self::MAX_CUSTOM) {
                    throw ErrorCode::InspectionCatalogLimit->problem();
                }

                if ($this->catalogues->nameTaken($kind, $nom)) {
                    throw self::doublon();
                }

                $entree = InspectionCatalogEntry::query()->create([
                    'kind' => $kind,
                    'name' => $nom,
                    'name_key' => InspectionCatalog::key($nom),
                    'floor' => $kind === CatalogKind::Zone ? ($etage ?? 0) : null,
                ]);
                $this->audit->handle('inspections.catalog.created', $user->id, ['kind' => $kind->value], $entree);

                return InspectionCatalogs::data($entree);
            });
        } catch (UniqueConstraintViolationException) {
            throw self::doublon();
        }
    }

    public static function doublon(): ValidationException
    {
        return ValidationException::withMessages(['name' => 'Ce nom existe déjà dans la liste.']);
    }
}
