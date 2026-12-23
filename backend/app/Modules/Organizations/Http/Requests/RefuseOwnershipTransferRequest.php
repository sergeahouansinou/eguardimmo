<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class RefuseOwnershipTransferRequest extends FormRequest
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
        return ['reason' => ['nullable', 'string', 'max:500', 'regex:/^[^\x00-\x08\x0B-\x1F\x7F<>]*$/u']];
    }

    public function reason(): ?string
    {
        $motif = trim((string) $this->string('reason'));

        return $motif === '' ? null : $motif;
    }
}
