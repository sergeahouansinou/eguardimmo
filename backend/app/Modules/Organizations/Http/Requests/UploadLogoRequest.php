<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests;

use App\Modules\Documents\PublicApi\AttachmentInspector;
use App\Modules\Organizations\Support\OrganizationLogo;
use Closure;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\UploadedFile;

final class UploadLogoRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Type lu sur le contenu (jamais sur le nom), polyglottes PHP refusés ; l'image est ensuite réencodée sans EXIF au stockage.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'file' => [
                'required',
                'file',
                'max:'.intdiv(OrganizationLogo::MAX_BYTES, 1024),
                'mimetypes:'.implode(',', OrganizationLogo::TYPES),
                'dimensions:min_width=16,min_height=16,max_width='.OrganizationLogo::MAX_SIDE.',max_height='.OrganizationLogo::MAX_SIDE,
                function (string $attribut, mixed $valeur, Closure $echec): void {
                    if ($valeur instanceof UploadedFile && app(AttachmentInspector::class)->problem($valeur->getRealPath()) !== null) {
                        $echec('Ce fichier n\'est pas une image acceptée.');
                    }
                },
            ],
        ];
    }

    public function logo(): UploadedFile
    {
        /** @var UploadedFile $fichier */
        $fichier = $this->file('file');

        return $fichier;
    }
}
