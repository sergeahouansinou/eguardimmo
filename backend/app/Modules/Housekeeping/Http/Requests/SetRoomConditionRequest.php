<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Requests;

use App\Modules\Housekeeping\Enums\RoomCondition;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class SetRoomConditionRequest extends FormRequest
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
            'condition' => ['required', Rule::enum(RoomCondition::class)],
            'note' => ['nullable', 'string', 'max:120', 'not_regex:/[<>]/'],
        ];
    }

    public function condition(): RoomCondition
    {
        return RoomCondition::from((string) $this->validated('condition'));
    }

    public function note(): ?string
    {
        $note = $this->filled('note') ? trim((string) $this->validated('note')) : '';

        return $note === '' ? null : $note;
    }
}
