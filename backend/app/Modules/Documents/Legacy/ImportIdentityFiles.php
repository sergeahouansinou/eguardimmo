<?php

declare(strict_types=1);

namespace App\Modules\Documents\Legacy;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Enums\LibraryKind;
use App\Modules\Documents\Enums\SubjectType;
use App\Shared\Legacy\LegacyFileIndex;
use App\Shared\Legacy\LegacyImport;
use stdClass;

/**
 * Pièce d'identité d'un ancien compte : sur la fiche de chaque locataire repris qui lui est lié, et dans chaque organisation dont il est titulaire.
 */
final readonly class ImportIdentityFiles
{
    private const array DOSSIERS = ['public-uploads/user_id_cards', 'storage-app/user_id_cards'];

    public function __construct(private LegacyLibraryFiler $classement) {}

    public function handle(LegacyImport $import, LegacyFileIndex $index): void
    {
        $import->source('users')->whereNotNull('id_card_file')->where('id_card_file', '<>', '')->orderBy('id')->each(function (object $compte) use ($import, $index): void {
            /** @var stdClass $compte */
            if ($compte->deleted_at !== null) {
                $import->reject('users', (int) $compte->id, 'id_card_document', 'compte supprimé');

                return;
            }

            $rattachements = [...$this->fichesLocataire($import, $compte), ...$this->organisationsTitulaire($import, $compte)];

            if ($rattachements === []) {
                $import->reject('users', (int) $compte->id, 'id_card_document', 'aucune organisation de rattachement');

                return;
            }

            foreach ($rattachements as $fichier) {
                $this->classement->locateAndFile($import, $index, $fichier, (string) $compte->id_card_file, self::DOSSIERS);
            }
        });
    }

    /**
     * @return list<LegacyFile>
     */
    private function fichesLocataire(LegacyImport $import, stdClass $compte): array
    {
        $fichiers = [];

        foreach ($import->source('tenants')->where('user_id', (int) $compte->id)->whereNull('deleted_at')->orderBy('id')->get() as $fiche) {
            /** @var stdClass $fiche */
            $partie = $import->find('tenants', (int) $fiche->id, 'party');
            $organisation = ImportFiles::organisation($import, $fiche->agency_id);

            if ($partie !== null && $organisation !== null) {
                $fichiers[] = new LegacyFile('tenants', (int) $fiche->id, 'id_card_document', $organisation, 'Pièce d\'identité', LibraryKind::Other, new DocumentSubject(SubjectType::Party->value, $partie));
            }
        }

        return $fichiers;
    }

    /**
     * @return list<LegacyFile>
     */
    private function organisationsTitulaire(LegacyImport $import, stdClass $compte): array
    {
        $fichiers = [];

        foreach ($import->source('agencies')->where('owner_id', (int) $compte->id)->where('is_deleted', false)->orderBy('id')->get() as $agence) {
            /** @var stdClass $agence */
            $organisation = $import->find('agencies', (int) $agence->id, 'organization');

            if ($organisation !== null) {
                $fichiers[] = new LegacyFile('agencies', (int) $agence->id, 'owner_id_card_document', $organisation, 'Pièce d\'identité du titulaire', LibraryKind::Other, new DocumentSubject(SubjectType::Organization->value, $organisation));
            }
        }

        return $fichiers;
    }
}
