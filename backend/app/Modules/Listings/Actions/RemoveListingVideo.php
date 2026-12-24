<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Enums\VideoStatus;
use App\Modules\Listings\Models\ListingVideo;
use App\Modules\Listings\Support\VideoRules;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Throwable;

final readonly class RemoveListingVideo
{
    public function __construct(private RecordAudit $audit) {}

    /**
     * La ligne reste (statut `removed`, avec ses signalements et commentaires) ; seuls les fichiers sont effacés, après la transaction : si l'effacement échoue, l'échec est signalé et le fichier orphelin reste à purger.
     */
    public function handle(ListingVideo $video): void
    {
        DB::transaction(function () use ($video): void {
            $video->forceFill(['status' => VideoStatus::Removed, 'removed_at' => now()])->save();
            $this->audit->handle('listings.video.removed', subject: $video, metadata: ['video_id' => $video->id, 'listing_id' => $video->listing_id]);
        });

        try {
            Storage::disk(VideoRules::DISK)->delete(array_values(array_filter([$video->path, $video->poster_path])));
        } catch (Throwable $erreur) {
            report($erreur);
        }
    }
}
