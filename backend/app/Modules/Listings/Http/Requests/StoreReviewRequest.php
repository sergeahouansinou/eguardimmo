<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\NewReviewData;
use App\Modules\Listings\Support\PlainText;
use Illuminate\Foundation\Http\FormRequest;

final class StoreReviewRequest extends FormRequest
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
            'rating' => ['required', 'integer', 'between:1,5'],
            'comment' => PlainText::text(1000),
        ];
    }

    public function toData(): NewReviewData
    {
        $commentaire = $this->filled('comment') ? trim((string) $this->validated('comment')) : null;

        return new NewReviewData((int) $this->validated('rating'), $commentaire === '' ? null : $commentaire);
    }
}
