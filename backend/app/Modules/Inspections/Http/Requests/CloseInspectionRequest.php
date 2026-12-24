<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Requests;

use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Inspections\Data\ClosingData;
use App\Modules\Inspections\Data\NewRemarkPhotoData;
use App\Modules\Inspections\Enums\SignatoryOutcome;
use Closure;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\UploadedFile;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class CloseInspectionRequest extends FormRequest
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
            'lock_version' => ['required', 'integer', 'min:1'],
            'file' => ['required', 'file', 'mimes:pdf', 'max:'.(int) (FileCategory::Supporting->maxBytes() / 1024)],
            'signatories' => ['required', 'array', 'min:1', 'max:10'],
            'signatories.*.name' => ['required', 'string', 'min:2', 'max:120'],
            'signatories.*.capacity' => ['required', 'string', 'min:2', 'max:60'],
            'signatories.*.date' => ['required', 'date_format:Y-m-d', 'before_or_equal:today', 'after_or_equal:2000-01-01'],
            'signatories.*.outcome' => ['required', 'string', Rule::enum(SignatoryOutcome::class)],
            'signatories.*.refusal_reason' => ['nullable', 'string', 'min:2', 'max:500'],
            'client' => ['required', 'array'],
            'client.first_name' => ['required', 'string', 'min:1', 'max:100'],
            'client.last_name' => ['required', 'string', 'min:1', 'max:100'],
            'client.email' => ['required', 'string', 'email:rfc', 'max:254'],
            'identity_photo' => ['nullable', 'file', 'mimes:jpg,jpeg,png,webp', 'max:'.AddInspectionElementRequest::MAX_PHOTO_KB],
        ];
    }

    /**
     * Le motif de refus est obligatoire pour un refus et interdit pour une signature.
     *
     * @return array<int, Closure(Validator): void>
     */
    public function after(): array
    {
        return [function (Validator $validateur): void {
            foreach ((array) $this->input('signatories', []) as $rang => $signataire) {
                if (! is_array($signataire)) {
                    continue;
                }

                $refus = ($signataire['outcome'] ?? null) === SignatoryOutcome::Refused->value;
                $motif = $signataire['refusal_reason'] ?? null;

                if ($refus && ! is_string($motif)) {
                    $validateur->errors()->add("signatories.{$rang}.refusal_reason", 'Le motif du refus est obligatoire.');
                }

                if (! $refus && $motif !== null && $motif !== '') {
                    $validateur->errors()->add("signatories.{$rang}.refusal_reason", 'Le motif ne se renseigne que pour un refus.');
                }
            }
        }];
    }

    public function toData(): ClosingData
    {
        $rapport = $this->file('file');
        $identite = $this->file('identity_photo');

        if (! $rapport instanceof UploadedFile) {
            throw new \LogicException('Fichier validé absent.');
        }

        /** @var list<array{name: string, capacity: string, date: string, outcome: string, refusal_reason?: string|null}> $signataires */
        $signataires = array_values((array) $this->validated('signatories'));

        return new ClosingData(
            (int) $this->validated('lock_version'),
            FileSource::path((string) $rapport->getRealPath()),
            $rapport->getClientOriginalName(),
            array_map(fn (array $s): array => [
                'name' => $s['name'],
                'capacity' => $s['capacity'],
                'date' => $s['date'],
                'outcome' => $s['outcome'],
                'refusal_reason' => $s['outcome'] === SignatoryOutcome::Refused->value ? (string) ($s['refusal_reason'] ?? '') : null,
            ], $signataires),
            [
                'first_name' => (string) $this->validated('client.first_name'),
                'last_name' => (string) $this->validated('client.last_name'),
                'email' => (string) $this->validated('client.email'),
            ],
            $identite instanceof UploadedFile ? new NewRemarkPhotoData(FileSource::path((string) $identite->getRealPath()), $identite->getClientOriginalName()) : null,
        );
    }
}
