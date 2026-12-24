<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Requests;

use App\Modules\Planning\Data\NewUnavailabilityData;
use App\Modules\Planning\Enums\UnavailabilityType;
use DateTimeImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class CreateUnavailabilityRequest extends FormRequest
{
    public const int MAX_DAYS = 366;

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
            'user_id' => ['required', 'uuid'],
            'type' => ['required', Rule::enum(UnavailabilityType::class)],
            'start_on' => ['required', 'date_format:Y-m-d', 'after:2000-01-01', 'before:2100-01-01'],
            'end_on' => ['required', 'date_format:Y-m-d', 'after_or_equal:start_on', 'before:2100-01-01'],
            'reason' => ['nullable', 'string', 'max:500', 'not_regex:/[<>]/'],
        ];
    }

    /**
     * @return list<callable(Validator): void>
     */
    public function after(): array
    {
        return [function (Validator $validator): void {
            if ($validator->errors()->isNotEmpty()) {
                return;
            }

            $jours = (new DateTimeImmutable((string) $this->input('start_on')))->diff(new DateTimeImmutable((string) $this->input('end_on')))->days;

            if ($jours >= self::MAX_DAYS) {
                $validator->errors()->add('end_on', 'La période ne peut pas dépasser 366 jours.');
            }
        }];
    }

    public function toData(): NewUnavailabilityData
    {
        /** @var array<string, mixed> $v */
        $v = $this->validated();

        return new NewUnavailabilityData(
            userId: (string) $v['user_id'],
            type: UnavailabilityType::from((string) $v['type']),
            startOn: (string) $v['start_on'],
            endOn: (string) $v['end_on'],
            reason: isset($v['reason']) && trim((string) $v['reason']) !== '' ? trim((string) $v['reason']) : null,
        );
    }
}
