<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Enums;

use App\Shared\Http\ApiProblem;

enum ErrorCode: string
{
    case TaskNotFound = 'housekeeping_task_not_found';
    case ItemNotFound = 'housekeeping_item_not_found';
    case LinkInvalid = 'housekeeping_link_invalid';
    case AssigneeInvalid = 'housekeeping_assignee_invalid';
    case InvalidTransition = 'housekeeping_invalid_transition';
    case TaskClosed = 'housekeeping_task_closed';
    case ChecklistLocked = 'housekeeping_checklist_locked';
    case IdempotencyKeyReused = 'idempotency_key_reused';

    public function problem(): ApiProblem
    {
        return new ApiProblem($this->value, $this->status(), $this->title(), $this->detail());
    }

    public function status(): int
    {
        return match ($this) {
            self::TaskNotFound, self::ItemNotFound => 404,
            self::LinkInvalid, self::AssigneeInvalid => 422,
            self::InvalidTransition, self::TaskClosed, self::ChecklistLocked, self::IdempotencyKeyReused => 409,
        };
    }

    public function title(): string
    {
        return match ($this) {
            self::TaskNotFound => 'Tâche de ménage introuvable',
            self::ItemNotFound => 'Élément de checklist introuvable',
            self::LinkInvalid => 'Lien invalide',
            self::AssigneeInvalid => 'Responsable invalide',
            self::InvalidTransition => 'Changement de statut impossible',
            self::TaskClosed => 'Tâche clôturée',
            self::ChecklistLocked => 'Checklist verrouillée',
            self::IdempotencyKeyReused => 'Clé d\'idempotence réutilisée',
        };
    }

    public function detail(): string
    {
        return match ($this) {
            self::TaskNotFound => 'Cette tâche de ménage n\'existe pas dans votre organisation.',
            self::ItemNotFound => 'Cet élément n\'existe pas dans la checklist de cette tâche.',
            self::LinkInvalid => 'Le bien ou le lot indiqué n\'existe pas dans votre organisation, ou le lot n\'appartient pas à ce bien.',
            self::AssigneeInvalid => 'Le responsable doit être un membre actif de votre organisation, hors comptable.',
            self::InvalidTransition => 'Le statut actuel de cette tâche ne permet pas cette action : rechargez-la.',
            self::TaskClosed => 'Une tâche terminée, inspectée ou annulée ne se réassigne plus.',
            self::ChecklistLocked => 'La checklist ne se coche que pendant que la tâche est en cours.',
            self::IdempotencyKeyReused => 'Cette clé a déjà servi pour une demande différente.',
        };
    }
}
