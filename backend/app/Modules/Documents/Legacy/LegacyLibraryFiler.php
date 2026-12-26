<?php

declare(strict_types=1);

namespace App\Modules\Documents\Legacy;

use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Enums\ErrorCode;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\Models\LibraryDocument;
use App\Modules\Documents\Support\StoredFileWriter;
use App\Modules\Documents\Support\SubjectGuard;
use App\Shared\Audit\RecordAudit;
use App\Shared\Http\ApiProblem;
use App\Shared\Legacy\LegacyFileIndex;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;

/**
 * Classe un ancien fichier dans la bibliothèque de son organisation, une seule fois.
 * Le plafond de stockage du plan ne s'applique pas : un fichier qui existait déjà n'est jamais refusé pour ce motif.
 */
final readonly class LegacyLibraryFiler
{
    public function __construct(
        private CurrentOrganization $organisation,
        private StoredFileWriter $ecriture,
        private SubjectGuard $sujets,
        private RecordAudit $audit,
    ) {}

    /**
     * @param  list<string>  $dossiers
     */
    public function locateAndFile(LegacyImport $import, LegacyFileIndex $index, LegacyFile $fichier, string $stocke, array $dossiers): void
    {
        if ($this->dejaRepris($import, $fichier)) {
            return;
        }

        $chemin = $index->locate($stocke, $dossiers);

        if ($chemin === null) {
            $import->reject($fichier->table, $fichier->id, $fichier->target, $index->missingReason($stocke));

            return;
        }

        $this->file($import, $fichier, $index->absolute($chemin));
    }

    public function file(LegacyImport $import, LegacyFile $fichier, string $chemin): void
    {
        if ($this->dejaRepris($import, $fichier)) {
            return;
        }

        if ($fichier->organizationId === null) {
            $import->reject($fichier->table, $fichier->id, $fichier->target, 'organisation non reprise');

            return;
        }

        $organisation = $fichier->organizationId;

        $import->once($fichier->table, $fichier->id, $fichier->target, fn (): ?string => $this->organisation->run(
            $organisation,
            fn (): ?string => $this->classer($import, $fichier, $chemin),
        ));
    }

    private function dejaRepris(LegacyImport $import, LegacyFile $fichier): bool
    {
        if ($import->find($fichier->table, $fichier->id, $fichier->target) === null) {
            return false;
        }

        $import->once($fichier->table, $fichier->id, $fichier->target, static fn (): ?string => null);

        return true;
    }

    private function classer(LegacyImport $import, LegacyFile $fichier, string $chemin): ?string
    {
        try {
            if ($fichier->subject !== null) {
                $this->sujets->ensure($fichier->subject);
            }

            $stocke = $this->ecriture->write(FileSource::path($chemin), $fichier->name, FileCategory::Supporting, $fichier->subject, null);
        } catch (ApiProblem $refus) {
            $motif = $refus->problemCode === ErrorCode::SubjectNotFound->value ? 'objet de rattachement introuvable' : 'fichier refusé : '.$refus->title;

            return $import->reject($fichier->table, $fichier->id, $fichier->target, $motif);
        }

        $entree = LibraryDocument::query()->create([
            'stored_file_id' => $stocke->id,
            'kind' => $fichier->kind,
            'filed_by_user_id' => null,
            'lock_version' => 1,
            ...(self::dateValide($fichier->createdAt) ? ['created_at' => $fichier->createdAt] : []),
        ]);

        $this->audit->handle('documents.library.imported', metadata: ['kind' => $fichier->kind->value, 'source_table' => $fichier->table], subject: $entree);

        return $entree->id;
    }

    private static function dateValide(?string $date): bool
    {
        return $date !== null && $date !== '' && ! str_starts_with($date, '0000') && strtotime($date) !== false;
    }
}
