<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Http\Requests;

use App\Modules\Bookings\Data\AgencyStayData;
use App\Modules\Bookings\Data\StayRequestData;
use App\Modules\Bookings\Support\StayRules;
use Illuminate\Foundation\Http\FormRequest;

final class StoreAgencyBookingRequest extends FormRequest
{
    private const string NOM = '/^[\p{L}\p{M}][\p{L}\p{M}\' .\x{2019}-]*$/u';

    private const string TEXTE = '/^(?:[^<>\p{C}]|\n)*$/u';

    public function authorize(): bool
    {
        return true;
    }

    /**
     * Ni `user_id`, ni `organization_id`, ni total, frais ou statut : le serveur les déduit de l'annonce et du compte authentifié.
     *
     * @return array<string, list<string>>
     */
    public function rules(): array
    {
        return [
            ...StayRules::agencyFields(),
            'first_name' => ['required', 'string', 'max:60', 'regex:'.self::NOM],
            'last_name' => ['required', 'string', 'max:60', 'regex:'.self::NOM],
            'email' => ['required', 'string', 'max:254', 'email:rfc'],
            'phone' => ['nullable', 'string', 'regex:/^[0-9+().\s-]{6,30}$/'],
            'notes' => ['nullable', 'string', 'max:500', 'regex:'.self::TEXTE],
        ];
    }

    public function toData(): StayRequestData
    {
        return new StayRequestData((string) $this->validated('listing_ref'), (string) $this->validated('check_in'), (string) $this->validated('check_out'), (int) $this->validated('guests'));
    }

    public function toAgencyData(): AgencyStayData
    {
        return new AgencyStayData(
            trim((string) $this->validated('first_name')),
            trim((string) $this->validated('last_name')),
            mb_strtolower(trim((string) $this->validated('email'))),
            $this->filled('phone') ? trim((string) $this->validated('phone')) : null,
            $this->filled('notes') ? trim((string) $this->validated('notes')) : null,
            $this->filled('nightly_price_minor') ? (int) $this->validated('nightly_price_minor') : null,
        );
    }
}
