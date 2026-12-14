<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class SendRemindersRequest extends FormRequest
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
            'targets' => ['required', 'array', 'list', 'min:1', 'max:100'],
            'targets.*' => ['required', 'array:lease_id,party_id'],
            'targets.*.lease_id' => ['required', 'uuid'],
            'targets.*.party_id' => ['required', 'uuid'],
        ];
    }

    /**
     * @return list<array{lease_id: string, party_id: string}>
     */
    public function targets(): array
    {
        $cibles = [];

        foreach ((array) $this->validated('targets') as $cible) {
            $paire = ['lease_id' => strtolower((string) $cible['lease_id']), 'party_id' => strtolower((string) $cible['party_id'])];
            $cibles[$paire['lease_id'].'|'.$paire['party_id']] = $paire;
        }

        return array_values($cibles);
    }
}
