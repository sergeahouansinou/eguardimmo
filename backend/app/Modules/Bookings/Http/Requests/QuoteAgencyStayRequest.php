<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Http\Requests;

use App\Modules\Bookings\Data\StayRequestData;
use App\Modules\Bookings\Support\StayRules;
use Illuminate\Foundation\Http\FormRequest;

final class QuoteAgencyStayRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Le client propose des dates, un nombre de voyageurs et, facultativement, un prix par nuit négocié ; jamais un total, des frais ou un statut.
     *
     * @return array<string, list<string>>
     */
    public function rules(): array
    {
        return StayRules::agencyFields();
    }

    public function toData(): StayRequestData
    {
        return new StayRequestData((string) $this->validated('listing_ref'), (string) $this->validated('check_in'), (string) $this->validated('check_out'), (int) $this->validated('guests'));
    }

    public function nightlyMinor(): ?int
    {
        return $this->filled('nightly_price_minor') ? (int) $this->validated('nightly_price_minor') : null;
    }
}
