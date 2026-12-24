<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests;

use App\Modules\Organizations\Data\UpdatePublicProfileData;
use Illuminate\Foundation\Http\FormRequest;

final class UpdatePublicProfileRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<string>>
     */
    public function rules(): array
    {
        return [
            'listed' => ['required', 'boolean'],
            'show_phone' => ['required', 'boolean'],
            'show_email' => ['required', 'boolean'],
        ];
    }

    public function toData(): UpdatePublicProfileData
    {
        return new UpdatePublicProfileData(
            $this->boolean('listed'),
            $this->boolean('show_phone'),
            $this->boolean('show_email'),
        );
    }
}
