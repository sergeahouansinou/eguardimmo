<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Requests;

use App\Modules\Leases\Enums\SignatureKind;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class SignTenantSignatureRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Ni nom ni date ne viennent du client : le serveur prend ceux de la fiche et de son horloge. `document_sha256` prouve quel
     * document la personne a eu sous les yeux.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'agree' => ['required', 'accepted'],
            'signature_kind' => ['required', 'string', Rule::enum(SignatureKind::class)],
            'document_sha256' => ['required', 'string', 'regex:/^[a-f0-9]{64}$/'],
        ];
    }

    public function kind(): SignatureKind
    {
        return SignatureKind::from((string) $this->validated('signature_kind'));
    }
}
