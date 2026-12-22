<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Requests;

use App\Modules\Housekeeping\Data\NewTaskData;
use App\Modules\Housekeeping\Enums\CleaningType;
use App\Modules\Housekeeping\Enums\Priority;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use Carbon\CarbonImmutable;
use Closure;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class CreateTaskRequest extends FormRequest
{
    public const int MAX_ITEMS = 30;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * Ni `status`, ni `reference`, ni `created_by_user_id`, ni `organization_id` : ils ne se lisent jamais du client.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(OrganizationDirectory $organisation): array
    {
        return [
            'property_id' => ['required', 'uuid'],
            'unit_id' => ['nullable', 'uuid'],
            'cleaning_type' => ['required', Rule::enum(CleaningType::class)],
            'priority' => ['nullable', Rule::enum(Priority::class)],
            'scheduled_on' => ['bail', 'required', 'date_format:Y-m-d', $this->withinWindow($organisation->timezone())],
            'assignee_user_id' => ['nullable', 'uuid'],
            'items' => ['nullable', 'array', 'max:'.self::MAX_ITEMS],
            'items.*' => ['nullable', 'string', 'min:1', 'max:120', 'not_regex:/[<>]/'],
            'notes' => ['nullable', 'string', 'max:1000', 'not_regex:/[<>]/'],
            'client_id' => ['nullable', 'uuid'],
        ];
    }

    public function toData(): NewTaskData
    {
        /** @var array<string, mixed> $v */
        $v = $this->validated();
        /** @var list<string> $elements */
        $elements = array_map(fn (mixed $e): string => trim((string) $e), array_values((array) ($v['items'] ?? [])));
        $notes = isset($v['notes']) ? trim((string) $v['notes']) : '';

        return new NewTaskData(
            propertyId: (string) $v['property_id'],
            unitId: isset($v['unit_id']) ? (string) $v['unit_id'] : null,
            cleaningType: CleaningType::from((string) $v['cleaning_type']),
            priority: isset($v['priority']) ? Priority::from((string) $v['priority']) : Priority::Normal,
            scheduledOn: (string) $v['scheduled_on'],
            assigneeUserId: isset($v['assignee_user_id']) ? (string) $v['assignee_user_id'] : null,
            items: array_values(array_filter($elements, fn (string $e): bool => $e !== '')),
            notes: $notes === '' ? null : $notes,
            clientId: isset($v['client_id']) ? (string) $v['client_id'] : null,
        );
    }

    /**
     * La date se compare au jour de l'organisation : ni passée, ni au-delà de 365 jours.
     */
    private function withinWindow(string $fuseau): Closure
    {
        return function (string $attribut, mixed $valeur, Closure $echec) use ($fuseau): void {
            $jour = CarbonImmutable::now($fuseau)->startOfDay();
            $date = CarbonImmutable::parse((string) $valeur, $fuseau)->startOfDay();

            if ($date->lessThan($jour)) {
                $echec('La date ne peut pas être passée.');
            } elseif ($date->greaterThan($jour->addDays(365))) {
                $echec('La date doit être dans les 365 prochains jours.');
            }
        };
    }
}
