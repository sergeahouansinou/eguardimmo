<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Requests;

use App\Modules\Maintenance\Http\Concerns\ContractInput;
use Illuminate\Foundation\Http\FormRequest;

final class UpdateContractRequest extends FormRequest
{
    use ContractInput;

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [...$this->contractRules(), 'lock_version' => ['nullable', 'integer', 'min:1']];
    }

    public function lockVersion(): ?int
    {
        return $this->filled('lock_version') ? (int) $this->validated('lock_version') : null;
    }
}
