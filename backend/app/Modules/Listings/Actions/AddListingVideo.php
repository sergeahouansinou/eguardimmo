<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Data\NewVideoData;
use App\Modules\Listings\Data\OrganizationVideoData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\VideoErrorCode;
use App\Modules\Listings\Enums\VideoStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingVideo;
use App\Modules\Listings\Queries\OrganizationVideos;
use App\Modules\Listings\Support\ListingPhotoGate;
use App\Modules\Listings\Support\ListingPhotoImage;
use App\Modules\Listings\Support\PublicRef;
use App\Modules\Listings\Support\VideoProbe;
use App\Modules\Listings\Support\VideoRules;
use App\Modules\Listings\Support\VideoScrubber;
use App\Shared\Audit\RecordAudit;
use finfo;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

final readonly class AddListingVideo
{
    private const int TENTATIVES = 3;

    public function __construct(private RecordAudit $audit, private OrganizationVideos $videos) {}

    /**
     * Suppose le contexte d'organisation. Le fichier est copié sous un nom régénéré, jamais réencodé, après neutralisation de ses métadonnées MP4 (position GPS comprise) ; sa durée est lue dans son en-tête, la durée déclarée ne sert que si le conteneur n'en porte pas. Le quota se vérifie sous le verrou de l'annonce, et les fichiers sont retirés si l'enregistrement échoue.
     */
    public function handle(Listing $annonce, string $userId, NewVideoData $donnees): OrganizationVideoData
    {
        if ($annonce->status === ListingStatus::Archived) {
            throw ErrorCode::ListingArchived->problem();
        }

        $this->assertRoom($annonce);

        $type = (new finfo(FILEINFO_MIME_TYPE))->file($donnees->videoPath);

        if (! is_string($type) || ! in_array($type, VideoRules::TYPES, true)) {
            throw VideoErrorCode::VideoInvalid->problem();
        }

        $duree = $this->duration($donnees, $type);
        VideoScrubber::scrub($donnees->videoPath, $type);
        $poster = $donnees->posterPath === null ? null : ListingPhotoGate::run(fn (): string => ListingPhotoImage::normalize((string) $donnees->posterPath));
        $disque = Storage::disk(VideoRules::DISK);
        $fichiers = [$this->store($donnees->videoPath), $poster === null ? null : (string) Str::uuid7()];

        try {
            if ($poster !== null && $fichiers[1] !== null) {
                $disque->put($fichiers[1], $poster);
            }

            $video = $this->create($annonce, $userId, $donnees, $type, $duree, $fichiers[0], $fichiers[1]);
        } catch (Throwable $erreur) {
            $disque->delete(array_values(array_filter($fichiers)));

            throw $erreur;
        }

        return $this->videos->views([$video])[0];
    }

    private function duration(NewVideoData $donnees, string $type): int
    {
        $lue = VideoProbe::duration($donnees->videoPath, $type);

        if ($lue === null && ($type !== 'video/webm' || $donnees->declaredSeconds === null)) {
            throw VideoErrorCode::VideoInvalid->problem();
        }

        $duree = $lue ?? (int) $donnees->declaredSeconds;

        if ($duree < 1 || $duree > VideoRules::MAX_SECONDS) {
            throw VideoErrorCode::VideoTooLong->problem();
        }

        return $duree;
    }

    private function store(string $chemin): string
    {
        $flux = fopen($chemin, 'rb');

        if ($flux === false) {
            throw VideoErrorCode::VideoInvalid->problem();
        }

        $nom = (string) Str::uuid7();

        try {
            Storage::disk(VideoRules::DISK)->writeStream($nom, $flux);
        } finally {
            fclose($flux);
        }

        return $nom;
    }

    private function create(Listing $annonce, string $userId, NewVideoData $donnees, string $type, int $duree, string $fichier, ?string $affiche): ListingVideo
    {
        for ($essai = 1; ; $essai++) {
            try {
                return DB::transaction(function () use ($annonce, $userId, $donnees, $type, $duree, $fichier, $affiche): ListingVideo {
                    Listing::query()->whereKey($annonce->id)->lockForUpdate()->firstOrFail();

                    if (ListingVideo::query()->where('listing_id', $annonce->id)->where('status', VideoStatus::Published->value)->count() >= VideoRules::MAX_PER_LISTING) {
                        throw VideoErrorCode::VideoLimitReached->problem();
                    }

                    $video = new ListingVideo;
                    $video->forceFill([
                        'public_ref' => PublicRef::generate(),
                        'listing_id' => $annonce->id,
                        'uploaded_by' => $userId,
                        'caption' => $donnees->caption,
                        'path' => $fichier,
                        'poster_path' => $affiche,
                        'mime_type' => $type,
                        'size_bytes' => (int) filesize($donnees->videoPath),
                        'duration_seconds' => $duree,
                        'status' => VideoStatus::Published,
                    ])->save();
                    $this->audit->handle('listings.video.added', subject: $annonce, metadata: ['video_id' => $video->id, 'duration_seconds' => $duree, 'size_bytes' => $video->size_bytes]);

                    return $video;
                });
            } catch (UniqueConstraintViolationException $erreur) {
                if ($essai >= self::TENTATIVES) {
                    throw $erreur;
                }
            }
        }
    }

    /**
     * Refus rapide avant de lire le fichier ; le contrôle sous verrou reste celui qui fait foi.
     */
    private function assertRoom(Listing $annonce): void
    {
        if (ListingVideo::query()->where('listing_id', $annonce->id)->where('status', VideoStatus::Published->value)->count() >= VideoRules::MAX_PER_LISTING) {
            throw VideoErrorCode::VideoLimitReached->problem();
        }
    }
}
