<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Support\PlainText;
use App\Modules\Listings\Support\VideoRules;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

final class StoreVideoCommentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Texte brut : toute balise est refusée plutôt que nettoyée.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'text' => PlainText::text(VideoRules::COMMENT_MAX, true),
            'parent_id' => ['nullable', 'string', 'uuid'],
        ];
    }

    /**
     * @return list<callable(Validator): void>
     */
    public function after(): array
    {
        return [function (Validator $validateur): void {
            if (! $validateur->errors()->has('text') && $this->text() === '') {
                $validateur->errors()->add('text', 'Le commentaire est vide.');
            }
        }];
    }

    public function text(): string
    {
        return is_string($this->input('text')) ? trim($this->input('text')) : '';
    }

    public function parentId(): ?string
    {
        return $this->filled('parent_id') ? (string) $this->validated('parent_id') : null;
    }
}
