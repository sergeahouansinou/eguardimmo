<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

use App\Modules\Documents\PublicApi\DocumentStore;
use Throwable;

final readonly class OrganizationLogoFiles
{
    public function __construct(private DocumentStore $documents) {}

    /**
     * Seul un logo déposé ici (sans sujet) se purge ; un logo repris de l'ancienne plateforme reste dans la bibliothèque.
     * Le logo est déjà remplacé quand la purge échoue : l'échec est signalé, le fichier orphelin reste à purger.
     */
    public function discard(?string $fileId): void
    {
        if ($fileId === null) {
            return;
        }

        try {
            $fichier = $this->documents->find($fileId);

            if ($fichier !== null && $fichier->subject === null) {
                $this->documents->purgeEarly($fileId);
            }
        } catch (Throwable $erreur) {
            report($erreur);
        }
    }
}
