<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests;

use App\Modules\Organizations\Enums\SettingsSection;
use App\Modules\Organizations\Support\SettingsSchema;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

final class UpdateOrganizationSettingRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return SettingsSchema::rules($this->section(), $this->all());
    }

    public function withValidator(Validator $validateur): void
    {
        $validateur->after(function (Validator $v): void {
            $inconnus = array_diff(array_keys($this->all()), array_keys(SettingsSchema::defaults($this->section())));

            foreach ($inconnus as $cle) {
                $v->errors()->add((string) $cle, 'Ce champ n\'est pas accepté.');
            }
        });
    }

    public function section(): SettingsSection
    {
        return SettingsSection::from((string) $this->route('section'));
    }

    /**
     * @return array<string, mixed>
     */
    public function values(): array
    {
        /** @var array<string, mixed> $valeurs */
        $valeurs = $this->validated();

        return SettingsSchema::normalize($this->section(), $valeurs);
    }

    protected function prepareForValidation(): void
    {
        $this->merge(SettingsSchema::normalize($this->section(), $this->all()));
    }
}
