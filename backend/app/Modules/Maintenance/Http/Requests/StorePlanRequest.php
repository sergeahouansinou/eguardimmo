<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Requests;

use App\Modules\Maintenance\Data\NewPlanData;
use App\Modules\Maintenance\Enums\PlanFrequency;
use App\Modules\Maintenance\Enums\Priority;
use App\Modules\Maintenance\Http\Support\IdempotencyHeader;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class StorePlanRequest extends FormRequest
{
    public const int POINTS_MAX = 30;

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
            'equipment_id' => ['required', 'uuid'],
            'title' => ['required', 'string', 'min:3', 'max:120'],
            'description' => ['nullable', 'string', 'max:1000'],
            'frequency' => ['nullable', Rule::enum(PlanFrequency::class)],
            'priority' => ['nullable', Rule::enum(Priority::class)],
            'estimated_minutes' => ['nullable', 'integer', 'min:1', 'max:1440'],
            'assignee_user_id' => ['nullable', 'uuid'],
            'checklist' => ['nullable', 'array', 'max:'.self::POINTS_MAX],
            'checklist.*' => ['required', 'string', 'min:1', 'max:200'],
            'notes' => ['nullable', 'string', 'max:1000'],
            'first_due_on' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:today'],
        ];
    }

    public function toData(): NewPlanData
    {
        /** @var array<string, mixed> $v */
        $v = $this->validated();
        /** @var list<string> $points */
        $points = array_values(array_map(fn (mixed $libelle): string => trim((string) $libelle), (array) ($v['checklist'] ?? [])));

        return new NewPlanData(
            (string) $v['equipment_id'],
            trim((string) $v['title']),
            isset($v['description']) ? trim((string) $v['description']) : null,
            isset($v['frequency']) ? PlanFrequency::from((string) $v['frequency']) : PlanFrequency::Annual,
            isset($v['priority']) ? Priority::from((string) $v['priority']) : Priority::Normal,
            isset($v['estimated_minutes']) ? (int) $v['estimated_minutes'] : null,
            isset($v['assignee_user_id']) ? (string) $v['assignee_user_id'] : null,
            $points,
            isset($v['notes']) ? trim((string) $v['notes']) : null,
            isset($v['first_due_on']) ? (string) $v['first_due_on'] : null,
            IdempotencyHeader::read($this),
        );
    }
}
