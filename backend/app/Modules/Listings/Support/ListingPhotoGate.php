<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

use App\Modules\Listings\Enums\ErrorCode;
use Closure;
use Illuminate\Support\Facades\Cache;

/**
 * Le décodage d'une image coûte de la mémoire et du processeur : au plus deux traitements à la fois sur toute la plateforme,
 * les suivants reçoivent 503 plutôt que d'épuiser le serveur. Verrous atomiques du cache partagé.
 */
final class ListingPhotoGate
{
    /**
     * @template T
     *
     * @param  Closure(): T  $traitement
     * @return T
     */
    public static function run(Closure $traitement): mixed
    {
        for ($emplacement = 1; $emplacement <= ListingPhotoRules::PROCESSING_SLOTS; $emplacement++) {
            $verrou = Cache::lock(ListingPhotoRules::processingLock($emplacement), ListingPhotoRules::PROCESSING_LOCK_SECONDS);

            if ($verrou->get()) {
                try {
                    return $traitement();
                } finally {
                    $verrou->release();
                }
            }
        }

        throw ErrorCode::PhotoProcessingBusy->problem();
    }
}
