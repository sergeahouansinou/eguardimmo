<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Requests;

use App\Modules\Identity\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Password;

final class UpdatePasswordRequest extends FormRequest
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
        $user = $this->user();

        return [
            'current_password' => [Rule::requiredIf($user instanceof User && $user->password !== null), 'nullable', 'string', 'max:255'],
            'password' => ['required', 'string', 'max:255', Password::defaults(), 'confirmed'],
        ];
    }

    public function currentPassword(): ?string
    {
        return $this->filled('current_password') ? (string) $this->input('current_password') : null;
    }

    public function newPassword(): string
    {
        return (string) $this->input('password');
    }
}
