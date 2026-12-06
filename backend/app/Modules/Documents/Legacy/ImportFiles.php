<?php

declare(strict_types=1);

namespace App\Modules\Documents\Legacy;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Enums\LibraryKind;
use App\Modules\Documents\Enums\SubjectType;
use App\Shared\Legacy\LegacyImport;
use stdClass;

/**
 * Fichiers de l'ancienne application, classés dans la bibliothèque des organisations reprises (ADR 0009).
 */
final readonly class ImportFiles
{
    private const array SANS_PLACE = [
        'recovery_actions' => 'pdf_path',
        'inspections' => 'report_pdf',
        'inspection_item_images' => 'path',
        'invoices' => 'pdf_path',
        'videos' => 'video_path',
        'adcards' => 'filename',
    ];

    private const array PIECES_DE_DOSSIER = [
        'id_card' => 'Pièce d\'identité du demandeur',
        'selfie' => 'Photo du demandeur',
        'registration_doc' => 'Justificatif d\'immatriculation',
        'logo' => 'Logo de l\'agence',
    ];

    public function __construct(
        private LegacyLibraryFiler $classement,
        private ImportReceiptFiles $quittances,
        private ImportIdentityFiles $identites,
    ) {}

    public function handle(LegacyImport $import): void
    {
        $index = LegacyFileIndex::open((string) config('documents.legacy_files_path'));

        $this->photos($import, $index);
        $this->resiliations($import, $index);
        $this->documentsLegaux($import, $index);
        $this->logos($import, $index);
        $this->dossiersAgence($import, $index);
        $this->quittances->handle($import, $index);
        $this->identites->handle($import, $index);
        $this->signalerSansPlace($import);
    }

    private function photos(LegacyImport $import, LegacyFileIndex $index): void
    {
        $agences = $import->source('announces')->pluck('agency_id', 'id')->all();

        $import->source('announce_images')->whereNotNull('image')->where('image', '<>', '')->orderBy('id')->each(function (object $ligne) use ($import, $index, $agences): void {
            /** @var stdClass $ligne */
            $annonce = (int) $ligne->announce_id;
            $lot = $import->find('announces', $annonce, 'unit');

            if ($lot === null && $import->find('announces', $annonce, 'property') === null) {
                $import->reject('announce_images', (int) $ligne->id, 'library_document', 'annonce non reprise');

                return;
            }

            if ($lot === null) {
                $import->anomaly('announce_images', (int) $ligne->id, 'photo d\'un immeuble à plusieurs lots : classée sans lot dans la bibliothèque');
            }

            $this->classement->locateAndFile($import, $index, new LegacyFile(
                'announce_images',
                (int) $ligne->id,
                'library_document',
                self::organisation($import, $agences[$annonce] ?? null),
                "Photo {$annonce}-{$ligne->id}",
                LibraryKind::Photo,
                $lot === null ? null : new DocumentSubject(SubjectType::Unit->value, $lot),
                isset($ligne->created_at) ? (string) $ligne->created_at : null,
            ), (string) $ligne->image, ['public-uploads/announces', 'storage-app/public/announces']);
        });
    }

    private function resiliations(LegacyImport $import, LegacyFileIndex $index): void
    {
        $import->source('user_announce')->whereNotNull('termination_summary_path')->where('termination_summary_path', '<>', '')->orderBy('id')->each(function (object $ligne) use ($import, $index): void {
            /** @var stdClass $ligne */
            $bail = $import->find('user_announce', (int) $ligne->id, 'lease');

            if ($bail === null) {
                $import->reject('user_announce', (int) $ligne->id, 'termination_document', 'bail non repris');

                return;
            }

            $this->classement->locateAndFile($import, $index, new LegacyFile(
                'user_announce',
                (int) $ligne->id,
                'termination_document',
                self::organisation($import, $ligne->agency_id),
                'Résiliation du bail',
                LibraryKind::Lease,
                new DocumentSubject(SubjectType::Lease->value, $bail),
            ), (string) $ligne->termination_summary_path, ['storage-app/terminations']);
        });
    }

    private function documentsLegaux(LegacyImport $import, LegacyFileIndex $index): void
    {
        $import->source('legal_documents')->whereNotNull('file_path')->where('file_path', '<>', '')->orderBy('id')->each(function (object $ligne) use ($import, $index): void {
            /** @var stdClass $ligne */
            $organisation = self::organisation($import, $ligne->agency_id);
            $bail = $ligne->lease_id === null ? null : $import->find('user_announce', (int) $ligne->lease_id, 'lease');
            $sujet = $bail !== null ? new DocumentSubject(SubjectType::Lease->value, $bail) : self::sujetSecondaire($import, $ligne, $organisation);

            $this->classement->locateAndFile($import, $index, new LegacyFile(
                'legal_documents',
                (int) $ligne->id,
                'library_document',
                $organisation,
                trim((string) ($ligne->name ?: $ligne->original_name)) ?: 'Document',
                $bail === null ? LibraryKind::Other : LibraryKind::Lease,
                $sujet,
                isset($ligne->created_at) ? (string) $ligne->created_at : null,
            ), (string) $ligne->file_path, ['storage-app/uploads', 'public-uploads/attachments']);
        });
    }

    private static function sujetSecondaire(LegacyImport $import, stdClass $ligne, ?string $organisation): ?DocumentSubject
    {
        $lot = ($ligne->announce_unit_id === null ? null : $import->find('announce_units', (int) $ligne->announce_unit_id, 'unit'))
            ?? ($ligne->announce_id === null ? null : $import->find('announces', (int) $ligne->announce_id, 'unit'));

        if ($lot !== null) {
            return new DocumentSubject(SubjectType::Unit->value, $lot);
        }

        $partie = $ligne->tenant_id === null ? null : $import->find('tenants', (int) $ligne->tenant_id, 'party');

        if ($partie !== null) {
            return new DocumentSubject(SubjectType::Party->value, $partie);
        }

        return $organisation === null ? null : new DocumentSubject(SubjectType::Organization->value, $organisation);
    }

    private function logos(LegacyImport $import, LegacyFileIndex $index): void
    {
        $import->source('agencies')->whereNotNull('logo')->where('logo', '<>', '')->orderBy('id')->each(function (object $ligne) use ($import, $index): void {
            /** @var stdClass $ligne */
            $organisation = self::organisation($import, $ligne->id);

            $this->classement->locateAndFile($import, $index, new LegacyFile(
                'agencies',
                (int) $ligne->id,
                'logo_document',
                $organisation,
                'Logo de l\'agence',
                LibraryKind::Other,
                $organisation === null ? null : new DocumentSubject(SubjectType::Organization->value, $organisation),
            ), (string) $ligne->logo, ['public-uploads/logos']);
        });
    }

    private function dossiersAgence(LegacyImport $import, LegacyFileIndex $index): void
    {
        $agences = $import->source('agency_applications')->pluck('approved_agency_id', 'id')->all();

        $import->source('agency_application_documents')->orderBy('id')->each(function (object $ligne) use ($import, $index, $agences): void {
            /** @var stdClass $ligne */
            $organisation = self::organisation($import, $agences[(int) $ligne->application_id] ?? null);

            if ($organisation === null) {
                $import->reject('agency_application_documents', (int) $ligne->id, 'library_document', 'dossier sans agence reprise');

                return;
            }

            $this->classement->locateAndFile($import, $index, new LegacyFile(
                'agency_application_documents',
                (int) $ligne->id,
                'library_document',
                $organisation,
                self::PIECES_DE_DOSSIER[(string) $ligne->type] ?? 'Pièce du dossier d\'agence',
                LibraryKind::Other,
                new DocumentSubject(SubjectType::Organization->value, $organisation),
                isset($ligne->created_at) ? (string) $ligne->created_at : null,
            ), (string) $ligne->path, ['storage-app/agency-applications']);
        });
    }

    private function signalerSansPlace(LegacyImport $import): void
    {
        $import->source('users')->whereNotNull('picture')->where('picture', '<>', '')->orderBy('id')->each(function (object $ligne) use ($import): void {
            /** @var stdClass $ligne */
            $import->anomaly('users', (int) $ligne->id, 'photo de profil non reprise : la refonte n\'en a pas');
        });

        foreach (self::SANS_PLACE as $table => $colonne) {
            $import->source($table)->whereNotNull($colonne)->where($colonne, '<>', '')->orderBy('id')->each(function (object $ligne) use ($import, $table): void {
                /** @var stdClass $ligne */
                $import->anomaly($table, (int) $ligne->id, 'fichier non repris : module non repris');
            });
        }
    }

    public static function organisation(LegacyImport $import, mixed $agence): ?string
    {
        return is_numeric($agence) ? $import->find('agencies', (int) $agence, 'organization') : null;
    }
}
