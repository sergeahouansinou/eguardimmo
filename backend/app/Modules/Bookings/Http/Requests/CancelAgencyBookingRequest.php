<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Http\Requests;

use App\Modules\Bookings\Enums\AgencyCancelReason;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class CancelAgencyBookingRequest extends FormRequest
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
        return ['reason' => ['required', Rule::enum(AgencyCancelReason::class)]];
    }

    public function reason(): AgencyCancelReason
    {
        return AgencyCancelReason::from((string) $this->validated('reason'));
    }
}
