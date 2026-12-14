<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class RemindInsurancesRequest extends FormRequest
{
    public const int MAX = 100;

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
            'lease_ids' => ['required', 'array', 'min:1', 'max:'.self::MAX],
            'lease_ids.*' => ['required', 'uuid', 'distinct'],
        ];
    }

    /**
     * @return list<string>
     */
    public function leaseIds(): array
    {
        /** @var array<string> $ids */
        $ids = $this->validated('lease_ids');

        return array_values($ids);
    }
}
