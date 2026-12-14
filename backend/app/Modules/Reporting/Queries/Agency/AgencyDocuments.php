<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Agency;

use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Reporting\Enums\ReportStatus;
use App\Modules\Reporting\Models\ManagementReport;

/**
 * Pièces des mandats (mandat signé, avenants, pièces déposées) et comptes rendus publiés au mandant.
 */
final readonly class AgencyDocuments
{
    public function __construct(private MandateDirectory $mandats, private DocumentStore $fichiers) {}

    /**
     * @param  list<MandateRecordData>  $mandats
     * @param  bool  $avecPieces  false : ni nom ni fichier des pièces de mandat, mandat signé compris
     * @param  string|null  $mandantPartyId  ajoute les comptes rendus publiés de ce mandant
     * @return list<array{kind: string, name: string, date: string, mandate_id: string|null, file_id: string|null, report_id: string|null, is_shared: bool}>
     */
    public function of(array $mandats, bool $avecPieces, ?string $mandantPartyId = null): array
    {
        $mandats = $avecPieces ? $mandats : [];
        $pieces = $this->mandats->documents(array_map(fn (MandateRecordData $m): string => $m->id, $mandats));
        $signes = array_filter($mandats, fn (MandateRecordData $m): bool => $m->signedFileId !== null);
        $noms = $this->fichiers->findMany([
            ...array_map(fn ($p): string => $p->storedFileId, $pieces),
            ...array_map(fn (MandateRecordData $m): string => (string) $m->signedFileId, array_values($signes)),
        ]);
        $documents = [];

        foreach ($pieces as $piece) {
            $fichier = $noms[$piece->storedFileId] ?? null;

            if ($fichier !== null) {
                $documents[$piece->storedFileId] = ['kind' => $piece->kind->value, 'name' => $fichier->displayName, 'date' => $piece->createdOn, 'mandate_id' => $piece->mandateId, 'file_id' => $fichier->id, 'report_id' => null, 'is_shared' => $piece->isShared];
            }
        }

        foreach ($signes as $mandat) {
            $fichier = $noms[(string) $mandat->signedFileId] ?? null;

            if ($fichier !== null) {
                $documents[$fichier->id] = ['kind' => 'signed_mandate', 'name' => $fichier->displayName, 'date' => $mandat->signedOn ?? $fichier->createdAt->toDateString(), 'mandate_id' => $mandat->id, 'file_id' => $fichier->id, 'report_id' => null, 'is_shared' => $documents[$fichier->id]['is_shared'] ?? false];
            }
        }

        $documents = array_values($documents);

        foreach ($mandantPartyId === null ? [] : ManagementReport::query()->where('mandant_party_id', $mandantPartyId)->where('status', ReportStatus::Published->value)->get() as $compteRendu) {
            $documents[] = ['kind' => 'management_report', 'name' => (string) $compteRendu->number, 'date' => (string) $compteRendu->published_at?->toDateString(), 'mandate_id' => null, 'file_id' => null, 'report_id' => $compteRendu->id, 'is_shared' => true];
        }

        usort($documents, fn (array $a, array $b): int => [$b['date'], $a['name']] <=> [$a['date'], $b['name']]);

        return $documents;
    }
}
