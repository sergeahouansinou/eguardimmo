<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Legacy;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\MemberStatus;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Enums\ScopeType;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Support\AccountNameSplitter;
use App\Shared\Audit\RecordAudit;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use stdClass;

final readonly class ImportMembers
{
    private const int NOM_MAX = 60;

    private const int ADRESSE_MAX = 254;

    public function __construct(
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    public function handle(LegacyImport $import): void
    {
        $import->source('collaborators')->orderBy('id')->each(function (object $ligne) use ($import): void {
            /** @var stdClass $ligne */
            if ($ligne->deleted_at !== null) {
                $import->anomaly('collaborators', (int) $ligne->id, 'collaborateur supprimé : non repris');

                return;
            }

            $import->once('collaborators', (int) $ligne->id, 'member', fn (): ?string => $this->creer($import, $ligne));
        });

        $this->signalerSansTitulaire($import);
    }

    private function creer(LegacyImport $import, stdClass $ancien): ?string
    {
        $ancienId = (int) $ancien->id;
        $organisation = $import->find('agencies', (int) $ancien->agency_id, 'organization');

        if ($organisation === null) {
            return $import->reject('collaborators', $ancienId, 'member', 'organisation non reprise');
        }

        $compteId = $import->find('users', (int) $ancien->user_id, 'user');

        if ($compteId === null) {
            return $import->reject('collaborators', $ancienId, 'member', 'compte non repris');
        }

        $titulaire = (int) $import->source('agencies')->where('id', $ancien->agency_id)->value('owner_id') === (int) $ancien->user_id;

        if (! $titulaire && Organization::query()->findOrFail($organisation)->kind === OrganizationKind::Individual) {
            $import->anomaly('collaborators', $ancienId, 'bailleur autonome : seul le titulaire est membre, collaborateur non repris');

            return null;
        }

        $role = $titulaire ? MemberRole::Owner : $this->role($import, $ancienId);

        if ($role === null) {
            return null;
        }

        $compte = User::withTrashed()->findOrFail($compteId);
        $adresse = Str::lower($compte->email);

        if (mb_strlen($adresse) > self::ADRESSE_MAX) {
            return $import->reject('collaborators', $ancienId, 'member', 'adresse e-mail du compte trop longue pour un membre');
        }

        return $this->contexte->run($organisation, function () use ($import, $ancien, $ancienId, $compte, $adresse, $role): ?string {
            $present = OrganizationMember::withTrashed()
                ->where(fn (Builder $q) => $q->where('user_id', $compte->id)->orWhere('email', $adresse))
                ->exists();

            if ($present) {
                return $import->reject('collaborators', $ancienId, 'member', 'compte déjà membre de l\'organisation');
            }

            [$prenom, $nom] = $this->identite($import, $ancien, $compte);

            if ($ancien->created_at === null) {
                $import->anomaly('collaborators', $ancienId, 'date de création absente : date de la reprise posée');
            }

            $creeLe = Carbon::parse($ancien->created_at ?? now());
            $modifieLe = Carbon::parse($ancien->updated_at ?? $creeLe);
            $desactiveLe = $compte->deleted_at ?? ((int) $ancien->is_active === 1 ? null : $modifieLe);

            if ($compte->trashed()) {
                $import->anomaly('collaborators', $ancienId, 'compte supprimé : membre désactivé');
            } elseif ($desactiveLe !== null) {
                $import->anomaly('collaborators', $ancienId, 'collaborateur inactif : membre désactivé');
            }

            $membre = new OrganizationMember;
            $membre->forceFill([
                'id' => (string) Str::uuid7($creeLe),
                'organization_id' => $this->contexte->id(),
                'user_id' => $compte->id,
                'email' => $adresse,
                'first_name' => $prenom,
                'last_name' => $nom,
                'role' => $role,
                'status' => $desactiveLe === null ? MemberStatus::Active : MemberStatus::Disabled,
                'scope_type' => ScopeType::All,
                'joined_at' => $creeLe,
                'disabled_at' => $desactiveLe,
                'created_at' => $creeLe,
                'updated_at' => $modifieLe,
            ])->saveQuietly();

            $this->audit->handle(
                'organizations.member.imported',
                metadata: ['legacy_id' => $ancienId, 'role' => $role->value, 'status' => $membre->status->value],
                subject: $membre,
            );

            return $membre->id;
        });
    }

    private function role(LegacyImport $import, int $ancienId): ?MemberRole
    {
        $roles = $import->source('roles')
            ->whereIn('id', $import->source('collaborator_role')->where('collaborator_id', $ancienId)->pluck('role_id')->all())
            ->pluck('libelle')
            ->map(fn (mixed $libelle): string => (string) $libelle)
            ->all();

        $role = match (true) {
            array_intersect($roles, ['super_admin', 'admin']) !== [] => MemberRole::Admin,
            array_intersect($roles, ['property_manager', 'technician']) !== [] => MemberRole::Manager,
            default => null,
        };

        if ($role === null) {
            $import->anomaly('collaborators', $ancienId, match (true) {
                $roles === [] => 'collaborateur sans rôle : non repris',
                in_array('property_owner', $roles, true) => 'ancien rôle propriétaire : pas de membre créé',
                default => 'rôle sans équivalent : collaborateur non repris',
            });
        } elseif (count($roles) > 1) {
            $import->anomaly('collaborators', $ancienId, 'plusieurs rôles : le plus élevé est retenu');
        }

        return $role;
    }

    /**
     * @return array{string, string}
     */
    private function identite(LegacyImport $import, stdClass $ancien, User $compte): array
    {
        $personne = $import->source('users')->where('id', $ancien->user_id)->first(['firstname', 'lastname']);
        $prenom = trim((string) ($personne->firstname ?? ''));
        $nom = trim((string) ($personne->lastname ?? ''));

        if ($prenom === '' || $nom === '') {
            $import->anomaly('collaborators', (int) $ancien->id, 'prénom ou nom absent : complété depuis le nom du compte');
            [$premier, $reste] = AccountNameSplitter::split($compte->name);
            $prenom = $prenom === '' ? $premier : $prenom;
            $nom = $nom === '' ? $reste : $nom;
        }

        if (mb_strlen($prenom) > self::NOM_MAX || mb_strlen($nom) > self::NOM_MAX) {
            $import->anomaly('collaborators', (int) $ancien->id, 'prénom ou nom tronqué à 60 caractères');
        }

        return [mb_substr($prenom, 0, self::NOM_MAX), mb_substr($nom, 0, self::NOM_MAX)];
    }

    private function signalerSansTitulaire(LegacyImport $import): void
    {
        $import->source('agencies')->orderBy('id')->each(function (object $ligne) use ($import): void {
            /** @var stdClass $ligne */
            $organisation = $import->find('agencies', (int) $ligne->id, 'organization');

            if ($organisation === null) {
                return;
            }

            $titulaire = $this->contexte->run($organisation, fn (): bool => OrganizationMember::query()
                ->where('role', MemberRole::Owner)
                ->where('status', MemberStatus::Active)
                ->exists());

            if (! $titulaire) {
                $import->anomaly('agencies', (int) $ligne->id, 'organisation sans titulaire actif');
            }
        });
    }
}
