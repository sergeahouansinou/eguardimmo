<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Listings\Data\StoredPhotoData;
use App\Modules\Listings\Data\StoredVideoData;
use App\Modules\Listings\Data\VideoPageData;
use App\Modules\Listings\Data\VideoViewData;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\VideoErrorCode;
use App\Modules\Listings\Enums\VideoStatus;
use App\Modules\Listings\Models\ListingVideo;
use App\Modules\Listings\Support\PublicRef;
use App\Modules\Listings\Support\VideoRules;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Shared\Tenancy\AcrossOrganizations;
use finfo;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Query\Builder as QueryBuilder;
use Illuminate\Pagination\Cursor;
use Illuminate\Support\Facades\Storage;
use Throwable;

/**
 * Lectures publiques : une vidéo publiée d'une annonce publiée d'une organisation non suspendue, jamais une autre ; le type est relu sur le contenu.
 */
final readonly class PublicVideos
{
    private const int SNIFF_BYTES = 4096;

    public function __construct(
        private VideoViews $vues,
        private OrganizationDirectory $organisations,
    ) {}

    public function published(string $ref): ListingVideo
    {
        return (PublicRef::isValid($ref) ? $this->visible()->where('public_ref', $ref)->first() : null) ?? throw VideoErrorCode::VideoNotFound->problem();
    }

    /**
     * Vidéo publiée même si son annonce ne l'est plus : l'agence doit pouvoir la retirer.
     */
    public function owned(string $ref): ListingVideo
    {
        return (PublicRef::isValid($ref) ? AcrossOrganizations::query(ListingVideo::class)->where('status', VideoStatus::Published->value)->where('public_ref', $ref)->first() : null) ?? throw VideoErrorCode::VideoNotFound->problem();
    }

    public function isVisible(ListingVideo $video): bool
    {
        return $this->visible()->whereKey($video->id)->exists();
    }

    public function feed(?string $userId, int $parPage, ?string $apres): VideoPageData
    {
        $page = $this->visible()->orderByDesc('id')->cursorPaginate($parPage, cursor: $apres === null ? null : Cursor::fromEncoded($apres));

        /** @var list<ListingVideo> $videos */
        $videos = array_values($page->items());

        return new VideoPageData($this->vues->many($videos, $userId), $page->hasMorePages(), $page->nextCursor()?->encode());
    }

    public function one(?string $userId, string $ref): VideoViewData
    {
        return $this->vues->many([$this->published($ref)], $userId)[0] ?? throw VideoErrorCode::VideoNotFound->problem();
    }

    public function file(string $ref): StoredVideoData
    {
        $video = $this->published($ref);
        $disque = Storage::disk(VideoRules::DISK);

        try {
            $flux = $disque->exists($video->path) ? $disque->readStream($video->path) : null;
            $debut = is_resource($flux) ? (string) fread($flux, self::SNIFF_BYTES) : '';

            if (is_resource($flux)) {
                fclose($flux);
            }

            $taille = $debut === '' ? 0 : $disque->size($video->path);
        } catch (Throwable $erreur) {
            report($erreur);

            throw VideoErrorCode::VideoNotFound->problem();
        }

        $type = $debut === '' ? false : (new finfo(FILEINFO_MIME_TYPE))->buffer($debut);

        if (! is_string($type) || ! in_array($type, VideoRules::TYPES, true) || $taille < 1) {
            throw VideoErrorCode::VideoNotFound->problem();
        }

        return new StoredVideoData($video->path, $taille, $type);
    }

    public function poster(string $ref): StoredPhotoData
    {
        $video = $this->published($ref);
        $disque = Storage::disk(VideoRules::DISK);

        try {
            $contenu = $video->poster_path !== null && $disque->exists($video->poster_path) ? $disque->get($video->poster_path) : null;
        } catch (Throwable $erreur) {
            report($erreur);
            $contenu = null;
        }

        $type = is_string($contenu) ? (new finfo(FILEINFO_MIME_TYPE))->buffer($contenu) : false;

        if (! is_string($contenu) || ! is_string($type) || ! in_array($type, VideoRules::POSTER_TYPES, true)) {
            throw VideoErrorCode::VideoNotFound->problem();
        }

        return new StoredPhotoData($contenu, $type);
    }

    /**
     * @return Builder<ListingVideo>
     */
    private function visible(): Builder
    {
        return AcrossOrganizations::query(ListingVideo::class)
            ->where('status', VideoStatus::Published->value)
            ->whereNotIn('organization_id', $this->organisations->suspendedIds())
            ->whereIn('listing_id', fn (QueryBuilder $q) => $q->select('id')->from('listings')->where('status', ListingStatus::Published->value));
    }
}
