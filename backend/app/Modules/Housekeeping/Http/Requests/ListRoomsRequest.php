<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Requests;

use App\Modules\Housekeeping\Enums\RoomCondition;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListRoomsRequest extends FormRequest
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
            'condition' => ['nullable', Rule::enum(RoomCondition::class)],
            'q' => ['nullable', 'string', 'max:100'],
        ];
    }

    public function condition(): ?RoomCondition
    {
        return $this->filled('condition') ? RoomCondition::from((string) $this->validated('condition')) : null;
    }

    public function term(): ?string
    {
        return $this->filled('q') ? trim((string) $this->validated('q')) : null;
    }
}
