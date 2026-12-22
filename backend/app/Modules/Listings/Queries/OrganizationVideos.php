<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Listings\Data\OrganizationVideoData;
use App\Modules\Listings\Enums\VideoErrorCode;
use App\Modules\Listings\Enums\VideoStatus;
use App\Modules\Listings\Models\ListingVideo;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;

/**
 * Vidéos de l'organisation courante : le scope global du modèle fait le cloisonnement, une vidéo d'une autre agence est introuvable.
 */
final readonly class OrganizationVideos
{
    public function __construct(private VideoStatistics $statistiques) {}

    public function get(string $id): ListingVideo
    {
        return (Str::isUuid($id) ? ListingVideo::query()->where('status', VideoStatus::Published->value)->find($id) : null) ?? throw VideoErrorCode::VideoNotFound->problem();
    }

    /**
     * @return list<OrganizationVideoData>
     */
    public function forListing(string $listingId): array
    {
        /** @var list<ListingVideo> $videos */
        $videos = array_values(ListingVideo::query()->where('listing_id', $listingId)->where('status', VideoStatus::Published->value)->orderBy('id')->get()->all());

        return $this->views($videos);
    }

    /**
     * @param  list<ListingVideo>  $videos
     * @return list<OrganizationVideoData>
     */
    public function views(array $videos): array
    {
        $compteurs = $this->statistiques->for(array_map(fn (ListingVideo $v): string => $v->id, $videos));

        return array_map(function (ListingVideo $v) use ($compteurs): OrganizationVideoData {
            $n = $compteurs[$v->id] ?? null;

            return new OrganizationVideoData($v->id, $v->public_ref, $v->listing_id, $v->caption, $v->duration_seconds, $v->size_bytes, $v->status, $v->poster_path !== null, $n->likes ?? 0, $n->comments ?? 0, $n->saves ?? 0, $n->shares ?? 0, CarbonImmutable::instance($v->created_at));
        }, $videos);
    }
}
