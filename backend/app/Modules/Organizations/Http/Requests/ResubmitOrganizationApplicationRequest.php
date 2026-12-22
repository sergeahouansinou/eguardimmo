<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests;

use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Http\Requests\Concerns\ValidatesOrganizationApplication;
use App\Modules\Organizations\Models\OrganizationApplication;
use Illuminate\Foundation\Http\FormRequest;

final class ResubmitOrganizationApplicationRequest extends FormRequest
{
    use ValidatesOrganizationApplication;

    /**
     * La demande d'un autre compte reste introuvable, avant toute validation du corps.
     */
    public function authorize(): bool
    {
        $this->application();

        return true;
    }

    /**
     * Les pièces déjà déposées restent : seules celles renvoyées les remplacent.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return $this->applicationRules(filesRequired: false);
    }

    public function application(): OrganizationApplication
    {
        $identifiant = $this->route('application');

        return OrganizationApplication::query()
            ->where('user_id', (string) $this->user()?->getAuthIdentifier())
            ->find(is_string($identifiant) ? $identifiant : '')
            ?? throw ErrorCode::ApplicationNotFound->problem();
    }
}
