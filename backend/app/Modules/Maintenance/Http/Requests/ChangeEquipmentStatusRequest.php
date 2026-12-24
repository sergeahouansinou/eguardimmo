<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Requests;

use App\Modules\Maintenance\Enums\EquipmentStatus;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ChangeEquipmentStatusRequest extends FormRequest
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
            'status' => ['required', Rule::enum(EquipmentStatus::class)],
            'lock_version' => ['nullable', 'integer', 'min:1'],
        ];
    }

    public function status(): EquipmentStatus
    {
        return EquipmentStatus::from((string) $this->validated('status'));
    }

    public function lockVersion(): ?int
    {
        return $this->filled('lock_version') ? (int) $this->validated('lock_version') : null;
    }
}
