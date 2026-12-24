<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Requests;

use App\Modules\Maintenance\Http\Support\IdempotencyHeader;
use Illuminate\Foundation\Http\FormRequest;

final class GeneratePlansRequest extends FormRequest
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
        return [];
    }

    public function idempotencyKey(): ?string
    {
        return IdempotencyHeader::readOptional($this);
    }
}
