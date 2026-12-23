<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class SendSignatureRequestRequest extends FormRequest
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
        return [
            'party_id' => ['required', 'uuid'],
        ];
    }
}
