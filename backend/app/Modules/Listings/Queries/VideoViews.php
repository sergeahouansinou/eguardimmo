<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Listings\Data\ListingViewData;
use App\Modules\Listings\Data\VideoCounts;
use App\Modules\Listings\Data\VideoViewData;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingVideo;
use App\Modules\Listings\Models\VideoLike;
use App\Modules\Listings\Models\VideoSave;
use App\Modules\Listings\Support\VideoTags;
use App\Shared\Tenancy\AcrossOrganizations;

final readonly class VideoViews
{
    public function __construct(
        private ListingViews $annonces,
        private VideoStatistics $statistiques,
        private VideoOwnership $gestion,
    ) {}

    /**
     * Les marqueurs `liked`, `saved` et `mine` ne sont renseignés que pour un compte connecté.
     *
     * @param  list<ListingVideo>  $videos
     * @return list<VideoViewData>
     */
    public function many(array $videos, ?string $userId): array
    {
        if ($videos === []) {
            return [];
        }

        $ids = array_map(fn (ListingVideo $v): string => $v->id, $videos);
        $vues = $this->listingViews(array_values(array_unique(array_map(fn (ListingVideo $v): string => $v->listing_id, $videos))));
        $compteurs = $this->statistiques->for($ids);
        $aimees = $userId === null ? [] : VideoLike::query()->where('user_id', $userId)->whereIn('video_id', $ids)->pluck('video_id')->all();
        $gardees = $userId === null ? [] : VideoSave::query()->where('user_id', $userId)->whereIn('video_id', $ids)->pluck('video_id')->all();
        $siennes = $userId === null ? [] : $this->gestion->organizationsOf($userId);
        $resultat = [];

        foreach ($videos as $video) {
            $annonce = $vues[$video->listing_id] ?? null;

            if ($annonce === null) {
                continue;
            }

            $nombres = $compteurs[$video->id] ?? new VideoCounts;
            $resultat[] = new VideoViewData(
                ref: $video->public_ref,
                agencyRef: $annonce->agencyRef,
                agencyName: $annonce->hostName,
                listingRef: $annonce->ref,
                listingTitle: $annonce->title,
                cityName: $annonce->city?->name,
                priceMinor: $annonce->priceMinor,
                currency: $annonce->currency,
                priceUnit: $annonce->priceUnit,
                kind: $annonce->kind,
                caption: $video->caption,
                tags: VideoTags::of($annonce->kind, $annonce->category, $annonce->areaM2, $annonce->rooms),
                hasPoster: $video->poster_path !== null,
                durationSeconds: $video->duration_seconds,
                likes: $nombres->likes,
                comments: $nombres->comments,
                saves: $nombres->saves,
                shares: $nombres->shares,
                liked: in_array($video->id, $aimees, true),
                saved: in_array($video->id, $gardees, true),
                mine: in_array($video->organization_id, $siennes, true),
            );
        }

        return $resultat;
    }

    /**
     * @param  list<string>  $listingIds
     * @return array<string, ListingViewData>
     */
    private function listingViews(array $listingIds): array
    {
        /** @var list<Listing> $annonces */
        $annonces = array_values(AcrossOrganizations::query(Listing::class)->whereIn('id', $listingIds)->get()->all());
        $vues = [];

        foreach ($this->annonces->many($annonces, true) as $vue) {
            $vues[$vue->id] = $vue;
        }

        return $vues;
    }
}
