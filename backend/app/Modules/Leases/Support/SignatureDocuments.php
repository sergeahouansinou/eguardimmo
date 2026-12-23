<?php

declare(strict_types=1);

namespace App\Modules\Leases\Support;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Data\StoredFileData;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Models\Lease;

/**
 * Fige le document présenté à la signature : une copie privée de la fiche de synthèse du bail (PDF, empreinte SHA-256) que ni
 * l'agence ni le locataire ne peuvent changer ensuite.
 */
final readonly class SignatureDocuments
{
    public function __construct(
        private DocumentStore $fichiers,
        private LeaseContracts $fiches,
    ) {}

    /**
     * @return array{file: StoredFileData, pages: int|null}
     */
    public function freeze(Lease $bail, LeaseView $vue): array
    {
        $pdf = $this->fiches->pdf($vue);
        $fichier = $this->fichiers->store(FileSource::contents($pdf), LeaseContracts::filename($bail->reference), FileCategory::Issued, DocumentSubject::tenantSpace($bail->id));

        return ['file' => $fichier, 'pages' => self::pages($pdf)];
    }

    /**
     * Contenu d'un fichier figé, vérifié contre son empreinte : un document altéré ne se sert ni ne se signe.
     */
    public function verified(string $fichierId, string $empreinte): string
    {
        $contenu = $this->fichiers->contents($fichierId);

        if (! hash_equals($empreinte, hash('sha256', $contenu))) {
            throw ErrorCode::SignatureDocumentAltered->problem();
        }

        return $contenu;
    }

    private static function pages(string $pdf): ?int
    {
        $total = preg_match_all('/\/Type\s*\/Page(?![A-Za-z])/', $pdf);

        return $total === false || $total === 0 ? null : $total;
    }
}
