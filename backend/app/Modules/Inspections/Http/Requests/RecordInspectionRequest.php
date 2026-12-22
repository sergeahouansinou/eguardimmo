<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Requests;

use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Inspections\Data\NewInspectionData;
use App\Modules\Inspections\Enums\InspectionKind;
use App\Modules\Inspections\Enums\InspectionPerformer;
use App\Modules\Inspections\Support\ReadsSignatories;
use Carbon\CarbonImmutable;
use Closure;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\UploadedFile;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class RecordInspectionRequest extends FormRequest
{
    use ReadsSignatories;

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
            'file' => ['nullable', 'file', 'mimes:pdf', 'max:'.(int) (FileCategory::Supporting->maxBytes() / 1024)],
            'kind' => ['required', 'string', Rule::enum(InspectionKind::class)],
            'performed_on' => ['required', 'date_format:Y-m-d', 'before_or_equal:today', 'after_or_equal:2000-01-01'],
            'performed_by' => ['required', 'string', Rule::enum(InspectionPerformer::class)],
            'exit_matches_entry' => ['nullable', 'boolean', 'prohibited_if:kind,entry'],
            'notes' => ['nullable', 'string', 'max:2000'],
            'client_id' => ['required', 'uuid'],
            ...$this->signatoryRules(),
        ];
    }

    /**
     * @return array<int, Closure(Validator): void>
     */
    public function after(): array
    {
        return [function (Validator $validateur): void {
            if (! $this->hasFile('file') && $this->filled('signatories')) {
                $validateur->errors()->add('signatories', 'Les signataires se renseignent à la clôture de l\'état des lieux.');
            }
        }];
    }

    public function uploaded(): ?UploadedFile
    {
        $fichier = $this->file('file');

        return $fichier instanceof UploadedFile ? $fichier : null;
    }

    public function toData(): NewInspectionData
    {
        return new NewInspectionData(
            InspectionKind::from((string) $this->validated('kind')),
            CarbonImmutable::parse((string) $this->validated('performed_on'))->startOfDay(),
            InspectionPerformer::from((string) $this->validated('performed_by')),
            $this->signatories(),
            $this->filled('exit_matches_entry') ? $this->boolean('exit_matches_entry') : null,
            is_string($this->validated('notes')) ? (string) $this->validated('notes') : null,
            (string) $this->validated('client_id'),
        );
    }
}
