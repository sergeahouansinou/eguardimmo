<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\Avatar;
use finfo;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Storage;

final class ShowAvatarController
{
    public function __invoke(Request $request): Response
    {
        /** @var User $user */
        $user = $request->user();
        $fichier = $user->avatar_file_id;
        $disque = Storage::disk(Avatar::DISK);

        if ($fichier === null || ! $disque->exists($fichier)) {
            throw ErrorCode::AvatarNotFound->problem();
        }

        $contenu = $disque->get($fichier);
        $type = is_string($contenu) ? (new finfo(FILEINFO_MIME_TYPE))->buffer($contenu) : false;

        if (! is_string($contenu) || ! is_string($type) || ! in_array($type, Avatar::TYPES, true)) {
            throw ErrorCode::AvatarNotFound->problem();
        }

        return new Response($contenu, 200, [
            'Content-Type' => $type,
            'Content-Length' => (string) strlen($contenu),
            'Content-Disposition' => 'inline',
            'X-Content-Type-Options' => 'nosniff',
            'Content-Security-Policy' => "default-src 'none'; sandbox",
            'Cache-Control' => 'private, max-age=3600',
            'Vary' => 'Authorization',
        ]);
    }
}
