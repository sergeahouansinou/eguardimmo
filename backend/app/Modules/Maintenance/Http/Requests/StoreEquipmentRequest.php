<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Requests;

use App\Modules\Maintenance\Data\NewEquipmentData;
use App\Modules\Maintenance\Enums\EquipmentCategory;
use App\Modules\Maintenance\Http\Support\IdempotencyHeader;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class StoreEquipmentRequest extends FormRequest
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
            'property_id' => ['required', 'uuid'],
            'unit_id' => ['nullable', 'uuid'],
            'name' => ['required', 'string', 'min:2', 'max:120'],
            'brand' => ['nullable', 'string', 'max:120'],
            'model' => ['nullable', 'string', 'max:120'],
            'serial_number' => ['nullable', 'string', 'max:120'],
            'category' => ['nullable', Rule::enum(EquipmentCategory::class)],
            'installed_on' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:1900-01-01'],
            'warranty_ends_on' => ['nullable', 'date_format:Y-m-d', ...($this->filled('installed_on') ? ['after_or_equal:installed_on'] : [])],
            'notes' => ['nullable', 'string', 'max:1000'],
        ];
    }

    public function toData(): NewEquipmentData
    {
        /** @var array<string, mixed> $v */
        $v = $this->validated();

        return new NewEquipmentData(
            (string) $v['property_id'],
            isset($v['unit_id']) ? (string) $v['unit_id'] : null,
            trim((string) $v['name']),
            isset($v['brand']) ? trim((string) $v['brand']) : null,
            isset($v['model']) ? trim((string) $v['model']) : null,
            isset($v['serial_number']) ? trim((string) $v['serial_number']) : null,
            isset($v['category']) ? EquipmentCategory::from((string) $v['category']) : EquipmentCategory::Other,
            isset($v['installed_on']) ? (string) $v['installed_on'] : null,
            isset($v['warranty_ends_on']) ? (string) $v['warranty_ends_on'] : null,
            isset($v['notes']) ? trim((string) $v['notes']) : null,
            IdempotencyHeader::read($this),
        );
    }
}
