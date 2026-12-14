<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class CollectionPreviewRequest extends FormRequest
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
            'lease' => ['required', 'uuid'],
            'amount' => ['nullable', 'integer', 'min:1', 'max:100000000000'],
            'received_on' => ['nullable', 'date_format:Y-m-d', 'before_or_equal:today'],
        ];
    }
}
