<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Requests;

use App\Modules\Documents\Data\FileSource;
use App\Modules\Inspections\Data\NewElementData;
use App\Modules\Inspections\Data\NewRemarkPhotoData;
use App\Modules\Inspections\Enums\ElementCondition;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\UploadedFile;
use Illuminate\Validation\Rule;

final class AddInspectionElementRequest extends FormRequest
{
    public const MAX_PHOTOS = 5;

    public const MAX_PHOTO_KB = 6144;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function validationData(): array
    {
        $donnees = $this->all();

        if (is_string($donnees['meter_reading'] ?? null)) {
            $donnees['meter_reading'] = str_replace(',', '.', trim($donnees['meter_reading']));
        }

        return $donnees;
    }

    /**
     * Le type réel des photos est vérifié par Documents sur le contenu, qui en retire aussi les métadonnées.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'zone' => ['required', 'string', 'max:80'],
            'type' => ['required', 'string', 'max:80'],
            'condition' => ['required', 'string', Rule::enum(ElementCondition::class)],
            'comment' => ['nullable', 'string', 'max:1000'],
            'meter_reading' => ['nullable', 'regex:/^\d{1,11}(\.\d{1,3})?$/'],
            'client_id' => ['required', 'uuid'],
            'photos' => ['sometimes', 'array', 'max:'.self::MAX_PHOTOS],
            'photos.*' => ['file', 'mimes:jpg,jpeg,png,webp', 'max:'.self::MAX_PHOTO_KB],
        ];
    }

    public function toData(): NewElementData
    {
        $photos = [];

        foreach ((array) $this->file('photos', []) as $fichier) {
            if ($fichier instanceof UploadedFile) {
                $photos[] = new NewRemarkPhotoData(FileSource::path((string) $fichier->getRealPath()), $fichier->getClientOriginalName());
            }
        }

        $commentaire = $this->validated('comment');

        return new NewElementData(
            (string) $this->validated('zone'),
            (string) $this->validated('type'),
            ElementCondition::from((string) $this->validated('condition')),
            is_string($commentaire) ? $commentaire : null,
            $this->meterReading(),
            (string) $this->validated('client_id'),
            $photos,
        );
    }

    private function meterReading(): ?string
    {
        $releve = $this->validated('meter_reading');

        if (! is_string($releve) || $releve === '') {
            return null;
        }

        [$entier, $decimales] = array_pad(explode('.', $releve, 2), 2, '');

        return sprintf('%d.%s', (int) $entier, str_pad($decimales, 3, '0'));
    }
}
