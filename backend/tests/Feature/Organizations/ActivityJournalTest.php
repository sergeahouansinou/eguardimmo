<?php

declare(strict_types=1);

use App\Shared\Audit\AuditLog;
use App\Shared\Audit\AuditSubjectLabels;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Feature\Banking\BankingContext;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\Organizations\ActivityContext as A;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\AgencyMandatesContext as Ag;

beforeEach(function (): void {
    $this->travelTo(now()->setTimeFromTimeString(A::AUJOURDHUI)->setDate(2026, 11, 21));
});

function actionsJournal(mixed $reponse): array
{
    return array_column($reponse->json('data'), 'action');
}

/**
 * @return array{org: mixed, owner: mixed, manager: mixed, accountant: mixed}
 */
function journalScene(object $test): array
{
    $scene = A::equipe();

    foreach (['rent.payment.recorded', 'organization_member.updated', 'messaging.support_access.granted', 'documents.file.downloaded', 'organizations.activity.exported', 'organizations.organization.suspended'] as $rang => $action) {
        A::entree($scene['org'], $action, ['occurred_at' => "2026-11-20 0{$rang}:00:00", 'actor_user_id' => $scene['owner']->id]);
    }

    M::basculer($test, $scene['owner']);

    return $scene;
}

const FENETRE = '?from=2026-11-20&to=2026-11-21';

it('compte les entrées par onglet et filtre par groupe', function (): void {
    ['org' => $org] = journalScene($this);

    $this->getJson(A::url($org, FENETRE.'&counts=1'))->assertOk()
        ->assertJsonPath('meta.total', 6)
        ->assertJsonPath('meta.counts', ['all' => 6, 'money' => 1, 'rights' => 3, 'documents' => 2]);

    $droits = $this->getJson(A::url($org, FENETRE.'&counts=1&group=rights'))->assertOk()
        ->assertJsonPath('meta.total', 3)
        ->assertJsonPath('meta.counts.all', 6);

    expect(actionsJournal($droits))->toBe(['organizations.organization.suspended', 'messaging.support_access.granted', 'organization_member.updated']);
});

it('trie du plus ancien au plus récent sur demande, avec curseur', function (): void {
    ['org' => $org] = journalScene($this);

    $page = $this->getJson(A::url($org, FENETRE.'&sort=oldest&per_page=2'))->assertOk();
    $suite = $this->getJson(A::url($org, FENETRE.'&sort=oldest&per_page=2&cursor='.$page->json('meta.next_cursor')))->assertOk();

    expect(actionsJournal($page))->toBe(['rent.payment.recorded', 'organization_member.updated'])
        ->and(actionsJournal($suite))->toBe(['messaging.support_access.granted', 'documents.file.downloaded']);
});

it('cherche dans le libellé de l\'action sans tenir compte des accents, et dans le nom des membres', function (): void {
    ['org' => $org, 'owner' => $owner] = journalScene($this);
    $owner->update(['name' => 'Titulaire Fixe']);

    expect(actionsJournal($this->getJson(A::url($org, FENETRE.'&field=action&q=telechargement'))->assertOk()))->toBe(['documents.file.downloaded'])
        ->and(actionsJournal($this->getJson(A::url($org, FENETRE.'&field=actor&q='.urlencode($owner->name)))->assertOk()))->toHaveCount(6)
        ->and(actionsJournal($this->getJson(A::url($org, FENETRE.'&field=actor&q=zzzz'))->assertOk()))->toBe([])
        ->and(actionsJournal($this->getJson(A::url($org, FENETRE.'&q=zzzz'))->assertOk()))->toBe([]);
});

it('la recherche par auteur ne révèle pas un membre qui a agi depuis son espace locataire', function (): void {
    ['org' => $org, 'owner' => $owner] = A::equipe();
    A::entree($org, 'rent.payment.recorded', ['actor_user_id' => $owner->id, 'route' => 'rent.tenant.payments.store']);
    M::basculer($this, $owner);

    expect(actionsJournal($this->getJson(A::url($org, '?field=actor&q='.urlencode($owner->name)))->assertOk()))->not->toContain('rent.payment.recorded');
});

it('résume le rôle et le montant, sans valeur personnelle', function (): void {
    ['org' => $org, 'owner' => $owner] = A::equipe();
    A::entree($org, 'organization_member.updated', ['occurred_at' => '2026-11-20 01:00:00', 'changes' => ['role' => ['old' => 'accountant', 'new' => 'manager'], 'job_title' => ['old' => null, 'new' => 'Comptable']]]);
    A::entree($org, 'rent_payment.created', ['occurred_at' => '2026-11-20 02:00:00', 'changes' => ['amount' => ['old' => null, 'new' => 122000], 'currency' => ['old' => null, 'new' => 'EUR'], 'method' => ['old' => null, 'new' => 'transfer'], 'note' => ['old' => null, 'new' => '[masqué]']]]);
    A::entree($org, 'party.updated', ['occurred_at' => '2026-11-20 03:00:00', 'changes' => ['display_name' => ['old' => 'Jean Secret', 'new' => 'Jeanne Secret']]]);
    M::basculer($this, $owner);

    $r = $this->getJson(A::url($org, FENETRE))->assertOk()
        ->assertJsonPath('data.0.summary', null)
        ->assertJsonPath('data.1.summary', ['amount' => ['amount' => 122000, 'currency' => 'EUR'], 'method' => 'transfer'])
        ->assertJsonPath('data.2.summary', ['role' => ['old' => 'accountant', 'new' => 'manager']]);

    expect($r->getContent())->not->toContain('Secret')->not->toContain('Comptable');
});

it('donne la référence de l\'objet, la cherche et filtre par type d\'objet', function (): void {
    $scene = Ag::agence($this);
    $org = $scene['org'];
    M::basculer($this, M::titulaire($org));

    $r = $this->getJson(A::url($org, '?object_type=lease'))->assertOk();
    expect(array_unique(array_column(array_column($r->json('data'), 'subject'), 'label')))->toBe(["Bail {$scene['bail']->reference}"]);

    $trouves = $this->getJson(A::url($org, '?field=object&q='.$scene['mandat']->reference))->assertOk()->json('data');
    expect($trouves)->not->toBe([])
        ->and(array_unique(array_column(array_column($trouves, 'subject'), 'label')))->toBe(["Mandat {$scene['mandat']->reference}"]);

    $parties = $this->getJson(A::url($org, '?object_type=party'))->assertOk();
    expect($parties->json('data.0.subject.label'))->toBeNull()
        ->and($parties->getContent())->not->toContain('Chevalier');
});

it('la référence d\'une autre organisation n\'est jamais servie ni trouvée', function (): void {
    $scene = Ag::agence($this);
    $autre = C::organisation();
    A::entree($autre, 'leases.lease.signed', ['subject_type' => 'lease', 'subject_id' => $scene['bail']->id]);
    M::basculer($this, M::titulaire($autre));

    $this->getJson(A::url($autre, '?object_type=lease'))->assertOk()->assertJsonPath('data.0.subject.label', null);
    expect($this->getJson(A::url($autre, '?field=object&q='.$scene['bail']->reference))->assertOk()->json('data'))->toBe([]);
});

it('les nouveaux paramètres sont validés et ne changent pas les droits', function (): void {
    ['org' => $org, 'accountant' => $accountant, 'manager' => $manager] = journalScene($this);

    foreach (['group=autre', 'field=ip', 'sort=action', 'object_type=user_secret', 'q='.str_repeat('a', 101), 'counts=oui'] as $requete) {
        $this->getJson(A::url($org, '?'.$requete))->assertUnprocessable();
    }

    M::basculer($this, $accountant);
    $this->getJson(A::url($org, '?counts=1&q=paiement'))->assertForbidden();

    M::basculer($this, $manager);
    $this->getJson(A::url($org, '?counts=1&q=paiement'))->assertForbidden();
    $this->getJson(A::url($org, '?counts=1&subject_type=party&subject_id='.Str::uuid7()))->assertOk()
        ->assertJsonMissingPath('meta.counts')
        ->assertJsonMissingPath('meta.total');
});

it('l\'export applique le groupe affiché', function (): void {
    ['org' => $org] = journalScene($this);
    BankingContext::reauthentifier($this);

    $csv = $this->get(A::url($org, '/export'.FENETRE.'&group=money'))->assertOk()->streamedContent();

    expect($csv)->toContain('rent.payment.recorded')->not->toContain('documents.file.downloaded');
});

/**
 * @return ArrayObject<string, int>
 */
function espionLibelles(): ArrayObject
{
    $appels = new ArrayObject(['labels' => 0, 'matching' => 0]);
    app(AuditSubjectLabels::class)->register('party', function (array $ids) use ($appels): array {
        $appels['labels']++;

        return [];
    }, function (string $terme) use ($appels): array {
        $appels['matching']++;

        return [];
    });

    return $appels;
}

it('résout la recherche une seule fois par requête, et sans libellés d\'objets à l\'export', function (): void {
    ['org' => $org] = journalScene($this);
    A::entree($org, 'party.updated', ['occurred_at' => '2026-11-20 08:00:00', 'subject_type' => 'party', 'subject_id' => (string) Str::uuid7()]);
    BankingContext::reauthentifier($this);
    $appels = espionLibelles();
    $distincts = function (Closure $appel): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        $appel();
        DB::disableQueryLog();

        return count(array_filter(DB::getQueryLog(), fn (array $q): bool => str_contains($q['query'], 'distinct "action"')));
    };

    expect($distincts(fn () => $this->getJson(A::url($org, FENETRE.'&counts=1&q=contact'))->assertOk()->assertJsonPath('meta.total', 1)))->toBe(1)
        ->and($appels->getArrayCopy())->toBe(['labels' => 1, 'matching' => 1]);

    $csv = '';
    expect($distincts(function () use ($org, &$csv): void {
        $csv = $this->get(A::url($org, '/export'.FENETRE.'&q=contact'))->assertOk()->streamedContent();
    }))->toBe(1)
        ->and($appels->getArrayCopy())->toBe(['labels' => 1, 'matching' => 2])
        ->and($csv)->toContain('party.updated')->not->toContain('rent.payment.recorded');
});

it('compte tous les onglets d\'une recherche même quand le groupe affiché n\'a aucun résultat', function (): void {
    ['org' => $org] = journalScene($this);

    $this->getJson(A::url($org, FENETRE.'&counts=1&group=rights&field=action&q=paiement'))->assertOk()
        ->assertJsonPath('data', [])
        ->assertJsonPath('meta.total', 0)
        ->assertJsonPath('meta.counts', ['all' => 1, 'money' => 1, 'rights' => 0, 'documents' => 0]);
});

it('un premier export cherché par son libellé contient sa propre ligne', function (): void {
    ['org' => $org, 'owner' => $owner] = A::equipe();
    M::basculer($this, $owner);
    BankingContext::reauthentifier($this);

    $csv = $this->get(A::url($org, '/export?field=action&q='.urlencode('export du journal')))->assertOk()->streamedContent();

    expect($csv)->toContain('organizations.activity.exported');
});

it('audite le groupe, le type d\'objet et la présence d\'une recherche, jamais le texte saisi', function (): void {
    ['org' => $org] = journalScene($this);
    BankingContext::reauthentifier($this);
    $audit = function (string $requete) use ($org): AuditLog {
        $this->travel(1)->seconds();
        $this->get(A::url($org, '/export'.$requete))->assertOk()->streamedContent();

        return AuditLog::query()->where('action', 'organizations.activity.exported')->latest('occurred_at')->firstOrFail();
    };

    $filtre = $audit(FENETRE.'&group=money&object_type=lease&q=Chevalier');
    expect($filtre->metadata)->toEqual(['from' => '2026-11-20', 'to' => '2026-11-21', 'rows' => 0, 'group' => 'money', 'object_type' => 'lease', 'searched' => true])
        ->and((string) json_encode($filtre->metadata))->not->toContain('Chevalier');

    $this->getJson(A::url($org, '/'.$filtre->id))->assertOk()
        ->assertJsonPath('data.metadata.group', 'money')
        ->assertJsonPath('data.metadata.object_type', 'lease')
        ->assertJsonPath('data.metadata.searched', true);

    expect($audit('')->metadata)->toMatchArray(['group' => null, 'object_type' => null, 'searched' => false]);
});
