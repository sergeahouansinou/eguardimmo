<?php

declare(strict_types=1);

namespace App\Modules\Listings\Listeners;

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Listings\Models\VideoComment;
use App\Modules\Listings\Models\VideoLike;
use App\Modules\Listings\Models\VideoReport;
use App\Modules\Listings\Models\VideoSave;
use App\Modules\Listings\Models\VideoShare;
use Illuminate\Support\Facades\DB;

/**
 * Le compte est marqué supprimé : ses j'aime, enregistrements et partages n'ont plus d'objet, ses commentaires sont vidés et masqués avec leurs réponses, le texte libre de ses signalements s'efface.
 */
final class EraseDeletedAccountVideos
{
    public function handle(AccountDeleted $evenement): void
    {
        DB::transaction(function () use ($evenement): void {
            VideoLike::query()->where('user_id', $evenement->userId)->delete();
            VideoSave::query()->where('user_id', $evenement->userId)->delete();
            VideoShare::query()->where('user_id', $evenement->userId)->delete();
            VideoReport::query()->where('user_id', $evenement->userId)->update(['details' => null]);

            $propres = VideoComment::query()->where('user_id', $evenement->userId)->pluck('id')->all();
            VideoComment::query()->whereIn('parent_id', $propres)->update(['deleted_at' => now()]);
            VideoComment::withTrashed()->where('user_id', $evenement->userId)->update(['body' => '']);
            VideoComment::query()->where('user_id', $evenement->userId)->update(['deleted_at' => now()]);
        });
    }
}
