<?php

declare(strict_types=1);

namespace App\Modules\Identity\Legacy;

use App\Modules\Identity\Actions\ReplaceAvatar;
use App\Modules\Identity\Models\User;
use App\Shared\Http\ApiProblem;
use App\Shared\Legacy\LegacyFileIndex;
use App\Shared\Legacy\LegacyImport;
use stdClass;

/**
 * Photo de profil de l'ancienne application, tant que le compte n'en a pas déposé une.
 */
final readonly class ImportAvatars
{
    private const array DOSSIERS = ['public-uploads/pictures', 'storage-app/uploads/pictures'];

    public function __construct(private ReplaceAvatar $avatar) {}

    public function handle(LegacyImport $import): void
    {
        $index = LegacyFileIndex::open((string) config('documents.legacy_files_path'));

        $import->source('users')->whereNotNull('picture')->where('picture', '<>', '')->orderBy('id')->each(function (object $ligne) use ($import, $index): void {
            /** @var stdClass $ligne */
            $import->once('users', (int) $ligne->id, 'avatar', fn (): ?string => $this->reprendre($import, $index, $ligne));
        });
    }

    private function reprendre(LegacyImport $import, LegacyFileIndex $index, stdClass $ligne): ?string
    {
        $ancienId = (int) $ligne->id;
        $compte = User::query()->find($import->find('users', $ancienId, 'user'));

        if ($compte === null) {
            return $import->reject('users', $ancienId, 'avatar', 'compte supprimé ou non repris');
        }

        if ($compte->avatar_file_id !== null) {
            return $import->reject('users', $ancienId, 'avatar', 'photo déjà déposée dans la nouvelle application');
        }

        $chemin = $index->locate((string) $ligne->picture, self::DOSSIERS);

        if ($chemin === null) {
            return $import->reject('users', $ancienId, 'avatar', $index->missingReason((string) $ligne->picture));
        }

        try {
            return $this->avatar->handle($compte, $index->absolute($chemin))->avatar_file_id;
        } catch (ApiProblem $refus) {
            return $import->reject('users', $ancienId, 'avatar', 'photo refusée : '.$refus->title);
        }
    }
}
