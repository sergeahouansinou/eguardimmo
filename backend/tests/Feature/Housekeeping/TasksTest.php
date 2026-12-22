<?php

declare(strict_types=1);

use App\Modules\Housekeeping\Models\HousekeepingTask;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Shared\Audit\AuditLog;
use Carbon\CarbonImmutable;
use Tests\Feature\Housekeeping\HousekeepingContext as H;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-12-22 09:00:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->site = C::site($this->org, ['name' => 'Résidence du Parc']);
    $this->lot = C::lot($this->org, $this->site, attributs: ['reference' => 'Chambre 2']);
    $this->actingAs($this->titulaire);
});

function tacheViaApi(array $corps = []): array
{
    return test()->postJson(H::url(test()->org, '/tasks'), H::corps(test()->site->id, $corps))->assertCreated()->json('data');
}

it('exige un jeton, la bonne organisation et, pour écrire, owner, admin ou manager', function (): void {
    $id = tacheViaApi()['id'];
    $lectures = [H::url($this->org, '/tasks'), H::url($this->org, "/tasks/{$id}"), H::url($this->org, '/rooms'), H::url($this->org, '/stats')];
    $ecritures = [
        ['post', H::url($this->org, '/tasks'), H::corps($this->site->id)],
        ['post', H::url($this->org, '/tasks/auto-assign'), []],
        ['post', H::url($this->org, "/tasks/{$id}/start"), []],
        ['post', H::url($this->org, "/tasks/{$id}/complete"), []],
        ['post', H::url($this->org, "/tasks/{$id}/inspect"), []],
        ['post', H::url($this->org, "/tasks/{$id}/reopen"), []],
        ['post', H::url($this->org, "/tasks/{$id}/cancel"), []],
        ['post', H::url($this->org, "/tasks/{$id}/assign"), ['assignee_user_id' => null]],
        ['patch', H::url($this->org, "/tasks/{$id}/items/0199f5d2-0000-7000-8000-000000000001"), ['done' => true]],
        ['put', H::url($this->org, "/rooms/{$this->lot->id}/condition"), ['condition' => 'dirty']],
    ];

    auth()->forgetGuards();
    foreach ($lectures as $url) {
        $this->getJson($url)->assertUnauthorized();
    }
    foreach ($ecritures as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertUnauthorized();
    }

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    foreach ($lectures as $url) {
        $this->getJson($url)->assertOk();
    }
    foreach ($ecritures as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    foreach ($lectures as $url) {
        $this->getJson($url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }
    foreach ($ecritures as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }
});

it('ne laisse jamais lire ni modifier la tâche d\'une autre organisation', function (): void {
    $autre = C::organisation();
    $etrangere = H::creer($autre);
    $base = H::url($this->org, "/tasks/{$etrangere->id}");

    $this->getJson($base)->assertNotFound()->assertJsonPath('code', 'housekeeping_task_not_found');
    foreach (['start', 'complete', 'inspect', 'reopen', 'cancel'] as $action) {
        $this->postJson("{$base}/{$action}")->assertNotFound()->assertJsonPath('code', 'housekeeping_task_not_found');
    }
    $this->postJson("{$base}/assign", ['assignee_user_id' => null])->assertNotFound()->assertJsonPath('code', 'housekeeping_task_not_found');
    $this->getJson(H::url($this->org, '/tasks/pas-un-uuid'))->assertNotFound();
    expect($this->getJson(H::url($this->org, '/tasks'))->assertOk()->json('data'))->toBe([])
        ->and(H::enBase($autre, $etrangere->id)->status->value)->toBe('pending');
});

it('crée une tâche en attente avec sa référence, son lot, sa checklist et son responsable, sans accepter les champs serveur', function (): void {
    $membre = C::membre($this->org, MemberRole::Manager);
    C::dans($this->org, fn () => OrganizationMember::query()->where('user_id', $membre->id)->update(['first_name' => 'Sandrine', 'last_name' => 'Coly']));
    $autreOrganisation = C::organisation();

    $donnees = tacheViaApi([
        'unit_id' => $this->lot->id, 'cleaning_type' => 'deep', 'priority' => 'high', 'assignee_user_id' => $membre->id,
        'items' => ['Aérer', '  ', 'Laver les sols'], 'notes' => 'Clés chez le gardien.',
        'status' => 'inspected', 'reference' => 'HK-000000', 'created_by_user_id' => (string) fake()->uuid(), 'organization_id' => $autreOrganisation->id,
    ]);

    expect($donnees['reference'])->toMatch('/^HK-[0-9A-F]{6}$/')
        ->and($donnees)->toMatchArray([
            'status' => 'pending', 'cleaning_type' => 'deep', 'priority' => 'high', 'scheduled_on' => '2026-12-23', 'notes' => 'Clés chez le gardien.',
            'property' => ['id' => $this->site->id, 'name' => 'Résidence du Parc', 'city' => $this->lot->property->address['city'] ?? $donnees['property']['city']],
            'unit' => ['id' => $this->lot->id, 'reference' => 'Chambre 2'],
            'assignee' => ['user_id' => $membre->id, 'name' => 'Sandrine Coly', 'active' => true],
            'checklist' => ['done' => 0, 'total' => 2], 'created_by_user_id' => $this->titulaire->id,
            'started_at' => null, 'completed_at' => null, 'inspected_by' => null, 'duration_minutes' => null,
        ])
        ->and(array_column($donnees['items'], 'label'))->toBe(['Aérer', 'Laver les sols'])
        ->and($donnees['assigned_at'])->not->toBeNull();

    $enBase = H::enBase($this->org, $donnees['id']);
    expect($enBase->organization_id)->toBe($this->org->id)->and($enBase->reference)->not->toBe('HK-000000');
    expect(C::dans($this->org, fn (): int => AuditLog::query()->where('subject_type', 'housekeeping_task')->count()))->toBeGreaterThan(0);
});

it('applique les valeurs par défaut : priorité normale, aucun lot, aucune assignation', function (): void {
    $donnees = tacheViaApi();

    expect($donnees)->toMatchArray(['priority' => 'normal', 'unit' => null, 'assignee' => null, 'assigned_at' => null, 'notes' => null, 'checklist' => ['done' => 0, 'total' => 0], 'items' => []]);
});

it('valide la saisie : date, bien, lot, type, priorité, responsable et checklist', function (): void {
    $url = H::url($this->org, '/tasks');
    $autreSite = C::site($this->org);
    $lotAutreSite = C::lot($this->org, $autreSite);
    $comptable = C::membre($this->org, MemberRole::Accountant);
    $etranger = C::organisation();
    $bienEtranger = C::site($etranger);

    $this->postJson($url, H::corps($this->site->id, ['scheduled_on' => '2026-12-21']))->assertUnprocessable()->assertJsonValidationErrors(['scheduled_on']);
    $this->postJson($url, H::corps($this->site->id, ['scheduled_on' => '2027-12-23']))->assertUnprocessable()->assertJsonValidationErrors(['scheduled_on']);
    $this->postJson($url, H::corps($this->site->id, ['scheduled_on' => '23/12/2026']))->assertUnprocessable()->assertJsonValidationErrors(['scheduled_on']);
    $this->postJson($url, H::corps($this->site->id, ['scheduled_on' => '2026-12-22']))->assertCreated();
    $this->postJson($url, H::corps($this->site->id, ['scheduled_on' => '2027-12-22']))->assertCreated();
    $this->postJson($url, ['cleaning_type' => 'departure', 'scheduled_on' => '2026-12-23'])->assertUnprocessable()->assertJsonValidationErrors(['property_id']);
    $this->postJson($url, H::corps($this->site->id, ['cleaning_type' => 'peinture']))->assertUnprocessable()->assertJsonValidationErrors(['cleaning_type']);
    $this->postJson($url, H::corps($this->site->id, ['priority' => 'critique']))->assertUnprocessable()->assertJsonValidationErrors(['priority']);
    $this->postJson($url, H::corps($this->site->id, ['items' => array_fill(0, 31, 'Élément')]))->assertUnprocessable()->assertJsonValidationErrors(['items']);
    $this->postJson($url, H::corps($this->site->id, ['items' => [str_repeat('a', 121)]]))->assertUnprocessable()->assertJsonValidationErrors(['items.0']);
    $this->postJson($url, H::corps($this->site->id, ['notes' => '<script>']))->assertUnprocessable()->assertJsonValidationErrors(['notes']);
    $this->postJson($url, H::corps($this->site->id, ['unit_id' => $lotAutreSite->id]))->assertUnprocessable()->assertJsonPath('code', 'housekeeping_link_invalid');
    $this->postJson($url, H::corps($bienEtranger->id))->assertUnprocessable()->assertJsonPath('code', 'housekeeping_link_invalid');
    $this->postJson($url, H::corps($this->site->id, ['assignee_user_id' => $comptable->id]))->assertUnprocessable()->assertJsonPath('code', 'housekeeping_assignee_invalid');
    $this->postJson($url, H::corps($this->site->id, ['assignee_user_id' => (string) fake()->uuid()]))->assertUnprocessable()->assertJsonPath('code', 'housekeeping_assignee_invalid');
});

it('rejoue la création par client_id et refuse un autre contenu', function (): void {
    $client = (string) fake()->uuid();
    $premiere = $this->postJson(H::url($this->org, '/tasks'), H::corps($this->site->id, ['client_id' => $client, 'items' => ['A']]))->assertCreated()->json('data');
    $rejeu = $this->postJson(H::url($this->org, '/tasks'), H::corps($this->site->id, ['client_id' => $client, 'items' => ['A']]))->assertOk()->json('data');

    expect($rejeu['id'])->toBe($premiere['id']);
    $this->postJson(H::url($this->org, '/tasks'), H::corps($this->site->id, ['client_id' => $client, 'priority' => 'urgent']))->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');
    expect(C::dans($this->org, fn (): int => HousekeepingTask::query()->count()))->toBe(1);
});

it('liste par date décroissante avec filtres, recherche et pagination par curseur', function (): void {
    $membre = C::membre($this->org, MemberRole::Manager);
    C::dans($this->org, fn () => OrganizationMember::query()->where('user_id', $membre->id)->update(['first_name' => 'Sandrine', 'last_name' => 'Coly']));
    $autreSite = C::site($this->org, ['name' => 'Studio Carrières']);
    $a = H::creer($this->org, ['property_id' => $this->site->id, 'unit_id' => $this->lot->id, 'scheduled_on' => '2026-12-21', 'assignee_user_id' => $membre->id, 'status' => 'in_progress', 'reference' => 'HK-AAAAAA']);
    $b = H::creer($this->org, ['property_id' => $autreSite->id, 'scheduled_on' => '2026-12-23', 'priority' => 'urgent', 'cleaning_type' => 'deep', 'reference' => 'HK-BBBBBB']);
    $c = H::creer($this->org, ['property_id' => $this->site->id, 'scheduled_on' => '2026-12-22', 'status' => 'cancelled', 'reference' => 'HK-CCCCCC']);
    $ids = fn (string $q): array => array_column($this->getJson(H::url($this->org, "/tasks{$q}"))->assertOk()->json('data'), 'id');

    expect($ids(''))->toBe([$b->id, $c->id, $a->id])
        ->and($ids('?status=in_progress'))->toBe([$a->id])
        ->and($ids('?status=cancelled'))->toBe([$c->id])
        ->and($ids('?priority=urgent'))->toBe([$b->id])
        ->and($ids('?cleaning_type=deep'))->toBe([$b->id])
        ->and($ids("?assignee={$membre->id}"))->toBe([$a->id])
        ->and($ids('?assignee=me'))->toBe([])
        ->and($ids("?property={$autreSite->id}"))->toBe([$b->id])
        ->and($ids("?unit={$this->lot->id}"))->toBe([$a->id])
        ->and($ids('?from=2026-12-22&to=2026-12-22'))->toBe([$c->id])
        ->and($ids('?q=aaaaaa'))->toBe([$a->id])
        ->and($ids('?q=chambre'))->toBe([$a->id])
        ->and($ids('?q=carrieres'))->toBe([$b->id])
        ->and($ids('?q=sandrine'))->toBe([$a->id])
        ->and($ids('?q=%25'))->toBe([]);

    $page = $this->getJson(H::url($this->org, '/tasks?per_page=2'))->assertOk()->assertJsonPath('meta.has_more', true)->json();
    $suite = $this->getJson(H::url($this->org, '/tasks?per_page=2&cursor='.$page['meta']['next_cursor']))->assertOk()->assertJsonPath('meta.has_more', false)->json();

    expect(array_column($page['data'], 'id'))->toBe([$b->id, $c->id])->and(array_column($suite['data'], 'id'))->toBe([$a->id])->and($suite['meta']['next_cursor'])->toBeNull();
    $this->getJson(H::url($this->org, '/tasks?cursor=truc'))->assertUnprocessable();
    $this->getJson(H::url($this->org, '/tasks?status=autre'))->assertUnprocessable();
});

it('sert les compteurs de checklist en liste et les éléments seulement sur la fiche, avec le même résumé', function (): void {
    $id = tacheViaApi(['items' => ['A', 'B', 'C']])['id'];

    $liste = $this->getJson(H::url($this->org, '/tasks'))->assertOk()->json('data.0');
    $fiche = $this->getJson(H::url($this->org, "/tasks/{$id}"))->assertOk()->json('data');

    expect($liste['items'])->toBeNull()->and($liste['checklist'])->toBe(['done' => 0, 'total' => 3])
        ->and($fiche['items'])->toHaveCount(3)
        ->and(array_diff_key($fiche, ['items' => 1]))->toBe(array_diff_key($liste, ['items' => 1]));
});

it('signale un responsable devenu inactif', function (): void {
    $membre = C::membre($this->org, MemberRole::Manager);
    $tache = H::creer($this->org, ['property_id' => $this->site->id, 'assignee_user_id' => $membre->id]);
    C::dans($this->org, fn () => OrganizationMember::query()->where('user_id', $membre->id)->update(['status' => 'suspended']));

    $this->getJson(H::url($this->org, "/tasks/{$tache->id}"))->assertOk()->assertJsonPath('data.assignee.active', false)->assertJsonPath('data.assignee.name', null);
});
