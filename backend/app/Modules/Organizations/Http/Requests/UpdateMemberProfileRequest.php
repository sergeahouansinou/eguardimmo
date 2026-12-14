<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests;

use App\Modules\Organizations\Data\MemberProfileData;
use App\Modules\Organizations\Enums\Civility;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class UpdateMemberProfileRequest extends FormRequest
{
    private const SANS_CONTROLE_NI_BALISE = 'regex:/^[^\x00-\x1F\x7F<>]+$/u';

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'first_name' => ['required', 'string', 'max:60', self::SANS_CONTROLE_NI_BALISE],
            'last_name' => ['required', 'string', 'max:60', self::SANS_CONTROLE_NI_BALISE],
            'civility' => ['present', 'nullable', Rule::enum(Civility::class)],
            'job_title' => ['present', 'nullable', 'string', 'max:120', self::SANS_CONTROLE_NI_BALISE],
        ];
    }

    public function toData(): MemberProfileData
    {
        $fonction = trim((string) $this->string('job_title'));

        return new MemberProfileData(
            trim((string) $this->string('first_name')),
            trim((string) $this->string('last_name')),
            Civility::tryFrom((string) $this->string('civility')),
            $fonction === '' ? null : $fonction,
        );
    }
}
