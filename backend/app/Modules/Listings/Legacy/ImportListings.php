<?php

declare(strict_types=1);

namespace App\Modules\Listings\Legacy;

use App\Modules\Geography\PublicApi\GeographyCatalog;
use App\Modules\Listings\Actions\AddListingPhoto;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Support\ListingUnitLink;
use App\Modules\Listings\Support\PublicRef;
use App\Shared\Audit\RecordAudit;
use App\Shared\Http\ApiProblem;
use App\Shared\Legacy\LegacyFileIndex;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use stdClass;

/**
 * Annonces de location publiées dans l'ancienne application, avec leurs photos. Une annonce à laquelle il manque une donnée
 * obligatoire reste en brouillon ; ventes et locaux commerciaux n'existent pas dans SeBook et sont rejetés.
 */
final readonly class ImportListings
{
    private const array DOSSIERS = ['public-uploads/announces', 'storage-app/public/announces'];

    public function __construct(
        private CurrentOrganization $organisation,
        private GeographyCatalog $villes,
        private LegacyListingFields $champs,
        private ListingUnitLink $lots,
        private AddListingPhoto $photos,
        private RecordAudit $audit,
    ) {}

    public function handle(LegacyImport $import): void
    {
        $index = LegacyFileIndex::open((string) config('documents.legacy_files_path'));
        $this->villes->seed();

        $annonces = $import->source('announces')->where('is_published', true)->whereNull('deleted_at')->orderBy('id')->get();

        foreach ($annonces as $ancienne) {
            /** @var stdClass $ancienne */
            $ancienId = (int) $ancienne->id;
            $organisation = $import->find('agencies', (int) $ancienne->agency_id, 'organization');

            if ($organisation === null) {
                $import->reject('announces', $ancienId, 'listing', 'agence non reprise');

                continue;
            }

            $this->organisation->run($organisation, function () use ($import, $index, $ancienne, $ancienId): void {
                $annonce = $import->once('announces', $ancienId, 'listing', fn (): ?string => $this->creer($import, $ancienne));

                if ($annonce !== null) {
                    $this->illustrer($import, $index, $ancienId, $annonce);
                }
            });
        }
    }

    private function creer(LegacyImport $import, stdClass $ancienne): ?string
    {
        $ancienId = (int) $ancienne->id;
        $lot = $import->find('announces', $ancienId, 'unit');

        if ($lot === null) {
            return $import->reject('announces', $ancienId, 'listing', 'lot non repris');
        }

        $champs = $this->champs->of($import, $ancienne);

        if ($champs === null) {
            return null;
        }

        try {
            $this->lots->attach($lot, null);
        } catch (ApiProblem $refus) {
            return $import->reject('announces', $ancienId, 'listing', 'lot refusé : '.$refus->title);
        }

        $creeLe = CarbonImmutable::parse($ancienne->created_at ?? now());
        $annonce = new Listing;
        $annonce->forceFill([
            ...$champs,
            'id' => (string) Str::uuid7($creeLe),
            'organization_id' => $this->organisation->id(),
            'public_ref' => PublicRef::generate(),
            'unit_id' => $lot,
            'lock_version' => 1,
            'created_at' => $creeLe,
            'updated_at' => CarbonImmutable::parse($ancienne->updated_at ?? $creeLe),
        ]);

        $manques = $annonce->missingForPublication();
        $annonce->forceFill($manques === []
            ? ['status' => ListingStatus::Published, 'published_at' => $creeLe]
            : ['status' => ListingStatus::Draft]);
        $annonce->saveQuietly();

        if ($manques !== []) {
            $import->anomaly('announces', $ancienId, 'annonce laissée en brouillon, à compléter : '.implode(', ', $manques));
        }

        $this->audit->handle('listings.listing.imported', metadata: ['legacy_id' => $ancienId, 'status' => $annonce->status->value], subject: $annonce);

        return $annonce->id;
    }

    private function illustrer(LegacyImport $import, LegacyFileIndex $index, int $ancienId, string $annonceId): void
    {
        $annonce = Listing::query()->find($annonceId);

        if ($annonce === null) {
            return;
        }

        $photos = $import->source('announce_images')->where('announce_id', $ancienId)->whereNotNull('image')->where('image', '<>', '')->orderBy('id')->get();

        foreach ($photos as $photo) {
            /** @var stdClass $photo */
            $import->once('announce_images', (int) $photo->id, 'listing_photo', fn (): ?string => $this->ajouter($import, $index, $photo, $annonce));
        }
    }

    private function ajouter(LegacyImport $import, LegacyFileIndex $index, stdClass $photo, Listing $annonce): ?string
    {
        $chemin = $index->locate((string) $photo->image, self::DOSSIERS);

        if ($chemin === null) {
            return $import->reject('announce_images', (int) $photo->id, 'listing_photo', $index->missingReason((string) $photo->image));
        }

        try {
            return $this->photos->handle($annonce, $index->absolute($chemin))->id;
        } catch (ApiProblem $refus) {
            return $import->reject('announce_images', (int) $photo->id, 'listing_photo', 'photo refusée : '.$refus->title);
        }
    }
}
