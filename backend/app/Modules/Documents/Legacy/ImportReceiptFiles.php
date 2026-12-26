<?php

declare(strict_types=1);

namespace App\Modules\Documents\Legacy;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Enums\LibraryKind;
use App\Modules\Documents\Enums\SubjectType;
use App\Modules\Documents\Models\StoredFile;
use App\Shared\Legacy\LegacyFileIndex;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;
use stdClass;

/**
 * Quittances archivées (empreinte vérifiée), puis avis, quittances et reçus que l'ancienne application nommait par leur référence.
 * Repris tels quels sur le bail, jamais régénérés.
 */
final readonly class ImportReceiptFiles
{
    private const string NOM = '/^(?:(\d+)_)?(?:(avis-loyer|quittance|recu)_)?([A-Z]{2}-\d+-[A-Z0-9]+)(?:_p(\d+))?\.pdf$/';

    private const array LIBELLES = ['avis-loyer' => 'Avis d\'échéance', 'quittance' => 'Quittance', 'recu' => 'Reçu de paiement'];

    public function __construct(private LegacyLibraryFiler $classement, private CurrentOrganization $organisation) {}

    public function handle(LegacyImport $import, LegacyFileIndex $index): void
    {
        $this->archivees($import, $index);

        foreach (['storage-app/receipts', 'public-uploads/receipts'] as $dossier) {
            foreach ($index->in($dossier) as $relatif) {
                $this->nomme($import, $index, $relatif);
            }
        }
    }

    private function archivees(LegacyImport $import, LegacyFileIndex $index): void
    {
        $import->source('receipts')->whereNotNull('quittance_archive_path')->where('quittance_archive_path', '<>', '')->orderBy('id')->each(function (object $avis) use ($import, $index): void {
            /** @var stdClass $avis */
            $bail = $avis->user_announce_id === null ? null : $import->find('user_announce', (int) $avis->user_announce_id, 'lease');

            if ($bail === null) {
                $import->reject('receipts', (int) $avis->id, 'archived_receipt_document', 'bail non repris');

                return;
            }

            $chemin = $index->locate((string) $avis->quittance_archive_path, ['storage-app/archive']);
            $empreinte = trim((string) ($avis->quittance_archive_hash ?? ''));

            if ($chemin !== null && $empreinte !== '' && ! hash_equals(strtolower($empreinte), (string) hash_file('sha256', $index->absolute($chemin)))) {
                $import->anomaly('receipts', (int) $avis->id, 'empreinte différente de celle enregistrée : fichier repris tel quel');
            }

            $this->classement->locateAndFile($import, $index, new LegacyFile(
                'receipts',
                (int) $avis->id,
                'archived_receipt_document',
                ImportFiles::organisation($import, $avis->agency_id),
                'Quittance '.(trim((string) $avis->quittance_reference) ?: (string) $avis->reference),
                LibraryKind::Lease,
                new DocumentSubject(SubjectType::Lease->value, $bail),
                (string) ($avis->quittance_issued_at ?: $avis->created_at),
            ), (string) $avis->quittance_archive_path, ['storage-app/archive']);
        });
    }

    private function nomme(LegacyImport $import, LegacyFileIndex $index, string $relatif): void
    {
        $cle = hash('sha256', $relatif);

        if (preg_match(self::NOM, basename($relatif), $morceaux) !== 1) {
            $import->anomaly('receipt_files', $relatif, 'nom de fichier non reconnu');

            return;
        }

        [, $avisId, $nature, $reference] = $morceaux;
        $page = $morceaux[4] ?? '';
        $avis = $this->avis($import, $avisId, $reference);

        if (is_string($avis)) {
            $import->reject('receipt_files', $relatif, 'library_document', $avis);

            return;
        }

        $bail = $avis->user_announce_id === null ? null : $import->find('user_announce', (int) $avis->user_announce_id, 'lease');

        if ($bail === null) {
            $import->reject('receipt_files', $relatif, 'library_document', 'bail non repris');

            return;
        }

        $organisation = ImportFiles::organisation($import, $avis->agency_id);
        $chemin = $index->absolute($relatif);

        if ($import->find('receipt_files', $cle, 'library_document') === null && $organisation !== null && $this->contenuDejaRepris($organisation, $bail, $chemin)) {
            $import->anomaly('receipt_files', $relatif, 'copie identique déjà reprise');

            return;
        }

        $this->classement->file($import, new LegacyFile(
            'receipt_files',
            $cle,
            'library_document',
            $organisation,
            self::libelle($nature, $reference, $avis).' '.$reference.($page === '' ? '' : " p{$page}"),
            LibraryKind::Lease,
            new DocumentSubject(SubjectType::Lease->value, $bail),
            (string) $avis->created_at,
        ), $chemin);
    }

    /**
     * L'avis désigné par le préfixe du nom quand il porte la référence, sinon le seul avis qui la porte.
     */
    private function avis(LegacyImport $import, string $avisId, string $reference): stdClass|string
    {
        if ($avisId !== '') {
            $designe = $import->source('receipts')->where('id', (int) $avisId)->first();

            if ($designe instanceof stdClass && in_array($reference, [(string) $designe->reference, (string) $designe->quittance_reference], true)) {
                return $designe;
            }
        }

        $porteurs = $import->source('receipts')->where(fn ($requete) => $requete->where('reference', $reference)->orWhere('quittance_reference', $reference))->limit(2)->get();
        $seul = $porteurs->first();

        if ($porteurs->count() > 1) {
            return 'plusieurs avis portent cette référence';
        }

        return $seul instanceof stdClass ? $seul : 'avis introuvable dans l\'ancienne base';
    }

    private static function libelle(string $nature, string $reference, stdClass $avis): string
    {
        if ($nature !== '') {
            return self::LIBELLES[$nature];
        }

        return $reference !== (string) $avis->quittance_reference && str_starts_with($reference, 'AL-') ? self::LIBELLES['avis-loyer'] : self::LIBELLES['quittance'];
    }

    private function contenuDejaRepris(string $organisation, string $bail, string $chemin): bool
    {
        $empreinte = (string) hash_file('sha256', $chemin);

        return $this->organisation->run($organisation, fn (): bool => StoredFile::query()
            ->where(['subject_type' => SubjectType::Lease->value, 'subject_id' => $bail, 'sha256' => $empreinte])
            ->exists());
    }
}
