<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Requests;

use App\Modules\Subscriptions\Enums\BillingInterval;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ChooseBillingPlanRequest extends FormRequest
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
            'plan' => ['required', 'string', 'regex:/^[a-z0-9_-]{1,64}$/'],
            'interval' => ['required', Rule::enum(BillingInterval::class)],
        ];
    }

    public function planCode(): string
    {
        return $this->string('plan')->toString();
    }

    public function billingInterval(): BillingInterval
    {
        return $this->enum('interval', BillingInterval::class) ?? BillingInterval::Month;
    }
}
