<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Support;

use App\Modules\Listings\Data\StoredVideoData;
use App\Modules\Listings\Enums\VideoErrorCode;
use App\Modules\Listings\Support\VideoRange;
use App\Modules\Listings\Support\VideoRules;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

final class VideoStreamResponse
{
    private const int BLOCK_BYTES = 65536;

    public static function make(StoredVideoData $video, ?string $entete): StreamedResponse
    {
        $plage = VideoRange::parse($entete, $video->size);

        if ($plage === false) {
            throw VideoErrorCode::VideoRangeNotSatisfiable->problem(['Content-Range' => "bytes */{$video->size}", 'Accept-Ranges' => 'bytes']);
        }

        $debut = $plage->start ?? 0;
        $longueur = $plage === null ? $video->size : $plage->length();
        $entetes = [
            'Content-Type' => $video->type,
            'Content-Length' => (string) $longueur,
            'Content-Disposition' => 'inline',
            'Accept-Ranges' => 'bytes',
            'X-Content-Type-Options' => 'nosniff',
            'Content-Security-Policy' => "default-src 'none'; sandbox",
            'Cache-Control' => 'public, max-age=300',
        ];

        if ($plage !== null) {
            $entetes['Content-Range'] = "bytes {$plage->start}-{$plage->end}/{$video->size}";
        }

        return new StreamedResponse(function () use ($video, $debut, $longueur): void {
            $flux = Storage::disk(VideoRules::DISK)->readStream($video->path);

            if (! is_resource($flux)) {
                return;
            }

            fseek($flux, $debut);
            $restant = $longueur;

            while ($restant > 0 && ! feof($flux)) {
                $bloc = fread($flux, min(self::BLOCK_BYTES, $restant));

                if ($bloc === false || $bloc === '') {
                    break;
                }

                echo $bloc;
                $restant -= strlen($bloc);
            }

            fclose($flux);
        }, $plage === null ? 200 : 206, $entetes);
    }
}
