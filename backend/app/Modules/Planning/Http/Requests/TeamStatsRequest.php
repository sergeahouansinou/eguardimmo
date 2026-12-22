<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class TeamStatsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Période semi-ouverte [from, to) des affectations « de la période ».
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'from' => ['required', 'date_format:Y-m-d', 'after:2000-01-01', 'before:2100-01-01'],
            'to' => ['required', 'date_format:Y-m-d', 'after:from', 'before:2100-01-02'],
        ];
    }

    public function from(): string
    {
        return (string) $this->validated('from');
    }

    public function to(): string
    {
        return (string) $this->validated('to');
    }
}
