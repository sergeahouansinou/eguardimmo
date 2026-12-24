<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests;

use App\Modules\Organizations\Support\ValidatesOrganizationApplication;
use Illuminate\Foundation\Http\FormRequest;

final class SubmitOrganizationApplicationRequest extends FormRequest
{
    use ValidatesOrganizationApplication;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return $this->applicationRules(filesRequired: true);
    }
}
