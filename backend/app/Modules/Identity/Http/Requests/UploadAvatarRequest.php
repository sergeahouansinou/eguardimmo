<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Requests;

use App\Modules\Identity\Support\Avatar;
use Closure;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\UploadedFile;

final class UploadAvatarRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Type lu sur le contenu (jamais sur le nom) ; l'image est ensuite réencodée sans EXIF et réduite à 1024 px.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'file' => [
                'bail',
                'required',
                'file',
                'max:'.intdiv(Avatar::MAX_BYTES, 1024),
                'mimetypes:'.implode(',', Avatar::TYPES),
                'dimensions:min_width=32,min_height=32,max_width='.Avatar::MAX_SOURCE_SIDE.',max_height='.Avatar::MAX_SOURCE_SIDE,
                function (string $attribut, mixed $valeur, Closure $echec): void {
                    if ($valeur instanceof UploadedFile && self::contientDuCode((string) file_get_contents((string) $valeur->getRealPath()))) {
                        $echec('Ce fichier n\'est pas une image acceptée.');
                    }
                },
            ],
        ];
    }

    private static function contientDuCode(string $contenu): bool
    {
        return preg_match('/<\?(php|=)|<script|<svg|<html/i', $contenu) === 1;
    }

    public function avatar(): UploadedFile
    {
        /** @var UploadedFile $fichier */
        $fichier = $this->file('file');

        return $fichier;
    }
}
