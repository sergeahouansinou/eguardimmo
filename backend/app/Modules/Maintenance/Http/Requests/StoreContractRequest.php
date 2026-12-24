<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Requests;

use App\Modules\Maintenance\Http\Concerns\ContractInput;
use Illuminate\Foundation\Http\FormRequest;

final class StoreContractRequest extends FormRequest
{
    use ContractInput;

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            ...$this->contractRules(),
            'supplier_profile_id' => ['required', 'uuid'],
            'renews_contract_id' => ['nullable', 'uuid'],
        ];
    }

    public function supplierProfileId(): string
    {
        return (string) $this->validated('supplier_profile_id');
    }

    public function renewsContractId(): ?string
    {
        return $this->filled('renews_contract_id') ? (string) $this->validated('renews_contract_id') : null;
    }
}
