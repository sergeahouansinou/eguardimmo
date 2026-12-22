<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\SettingsSection;
use App\Modules\Organizations\Models\OrganizationSetting;
use App\Modules\Organizations\Support\SettingsSchema;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Documents\DocumentsContext as D;

const REGLAGES_VALIDES = [
    'general' => ['document_language' => 'en', 'bank_holder' => 'Agence Mandat Sud', 'iban' => 'FR7630006000011234567890189', 'bic' => 'AGRIFRPP'],
    'billing' => ['payment_days' => 10, 'grace_days' => 4, 'late_rate_basis_points' => 800, 'auto_send_receipts' => true],
    'charges' => ['provision_mode' => 'estimated', 'regularization_enabled' => true, 'regularization_month' => 6, 'allocation_key' => 'surface', 'settlement' => 'spread_12'],
    'deposit' => ['cap_months' => 2, 'return_days_compliant' => 30, 'return_days_damaged' => 60, 'late_penalty_basis_points' => 1000],
    'irl' => ['enabled' => true, 'reference_quarter' => 3, 'reference_year' => 2026, 'index_hundredths' => 14527, 'notify_revisions' => false],
    'notifications' => [
        'due_days_before' => 7,
        'late_days_after' => 2,
        'channels' => ['email' => true, 'push' => true, 'in_app' => false],
        'events' => ['late_rent' => true, 'payment_recorded' => false, 'charges_regularization_due' => true, 'lease_signed' => true, 'certificate_renewal' => true, 'intervention_request' => false],
    ],
];

beforeEach(function (): void {
    $this->org = D::organisation();
    $this->titulaire = D::titulaire($this->org);
    $this->base = "/api/v1/org/{$this->org->id}/settings";
});

it('répond 401 sans session sur toutes les routes de réglages', function (): void {
    $this->getJson($this->base)->assertUnauthorized();
    $this->getJson("{$this->base}/billing")->assertUnauthorized();
    $this->putJson("{$this->base}/billing", REGLAGES_VALIDES['billing'])->assertUnauthorized();
    $this->deleteJson("{$this->base}/billing")->assertUnauthorized();
    $this->deleteJson($this->base)->assertUnauthorized();
});

it('sert les six sections avec leurs valeurs par défaut tant que rien n\'est enregistré', function (): void {
    $reponse = $this->actingAs($this->titulaire)->getJson($this->base)->assertOk();

    expect(array_column($reponse->json('data'), 'section'))->toBe(['general', 'billing', 'charges', 'deposit', 'irl', 'notifications']);

    foreach (SettingsSection::cases() as $i => $section) {
        $reponse->assertJsonPath("data.{$i}.customized", false)->assertJsonPath("data.{$i}.updated_at", null)->assertJsonPath("data.{$i}.values", SettingsSchema::defaults($section));
    }
});

it('laisse lire tous les rôles de l\'équipe', function (MemberRole $role): void {
    $this->actingAs(D::membre($this->org, $role))->getJson("{$this->base}/charges")->assertOk()->assertJsonPath('data.section', 'charges');
})->with([MemberRole::Admin, MemberRole::Manager, MemberRole::Accountant]);

it('réserve l\'écriture et la remise à zéro au titulaire et à l\'administrateur', function (MemberRole $role): void {
    $this->actingAs(D::membre($this->org, $role));

    $this->putJson("{$this->base}/billing", REGLAGES_VALIDES['billing'])->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    $this->deleteJson("{$this->base}/billing")->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    $this->deleteJson($this->base)->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    expect(DB::table('organization_settings')->count())->toBe(0);
})->with([MemberRole::Manager, MemberRole::Accountant]);

it('autorise l\'administrateur à écrire', function (): void {
    $this->actingAs(D::membre($this->org, MemberRole::Admin))->putJson("{$this->base}/billing", REGLAGES_VALIDES['billing'])->assertOk();
});

it('répond 404 sur l\'organisation d\'un autre locataire, en lecture comme en écriture, sans rien révéler', function (): void {
    $this->actingAs($this->titulaire)->putJson("{$this->base}/billing", REGLAGES_VALIDES['billing'])->assertOk();

    $autre = D::organisation();
    D::changerDeCompte($this, D::titulaire($autre));

    $this->getJson($this->base)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->getJson("{$this->base}/billing")->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->putJson("{$this->base}/billing", REGLAGES_VALIDES['billing'])->assertNotFound();
    $this->deleteJson("{$this->base}/billing")->assertNotFound();
    $this->deleteJson($this->base)->assertNotFound();

    $this->getJson("/api/v1/org/{$autre->id}/settings/billing")->assertOk()->assertJsonPath('data.customized', false)->assertJsonPath('data.values.payment_days', 5);
    expect(DB::table('organization_settings')->where('organization_id', $this->org->id)->count())->toBe(1);
});

it('enregistre puis relit chaque section', function (string $section): void {
    $this->actingAs($this->titulaire);

    $this->putJson("{$this->base}/{$section}", REGLAGES_VALIDES[$section])
        ->assertOk()->assertJsonPath('data.section', $section)->assertJsonPath('data.customized', true)->assertJsonPath('data.values', REGLAGES_VALIDES[$section]);
    $this->getJson("{$this->base}/{$section}")->assertOk()->assertJsonPath('data.values', REGLAGES_VALIDES[$section]);
    $this->getJson($this->base)->assertOk()->assertJsonCount(6, 'data');

    expect(DB::table('organization_settings')->where('section', $section)->count())->toBe(1);
})->with(array_keys(REGLAGES_VALIDES));

it('remplace la section existante sans créer de doublon', function (): void {
    $this->actingAs($this->titulaire);

    $this->putJson("{$this->base}/billing", REGLAGES_VALIDES['billing'])->assertOk();
    $this->putJson("{$this->base}/billing", [...REGLAGES_VALIDES['billing'], 'payment_days' => 20])->assertOk()->assertJsonPath('data.values.payment_days', 20);

    expect(DB::table('organization_settings')->count())->toBe(1);
});

it('remet une section aux valeurs par défaut sans toucher aux autres', function (): void {
    $this->actingAs($this->titulaire);
    $this->putJson("{$this->base}/billing", REGLAGES_VALIDES['billing'])->assertOk();
    $this->putJson("{$this->base}/charges", REGLAGES_VALIDES['charges'])->assertOk();

    $this->deleteJson("{$this->base}/billing")->assertOk()->assertJsonPath('data.customized', false)->assertJsonPath('data.values', SettingsSchema::defaults(SettingsSection::Billing));
    $this->getJson("{$this->base}/charges")->assertOk()->assertJsonPath('data.customized', true);
    $this->deleteJson("{$this->base}/billing")->assertOk();
});

it('remet les six sections aux valeurs par défaut', function (): void {
    $this->actingAs($this->titulaire);

    foreach (REGLAGES_VALIDES as $section => $valeurs) {
        $this->putJson("{$this->base}/{$section}", $valeurs)->assertOk();
    }

    $reponse = $this->deleteJson($this->base)->assertOk()->assertJsonCount(6, 'data');

    expect(array_unique(array_column($reponse->json('data'), 'customized')))->toBe([false])
        ->and(DB::table('organization_settings')->count())->toBe(0);
});

it('répond 404 sur une section inconnue', function (): void {
    $this->actingAs($this->titulaire);

    $this->getJson("{$this->base}/subscription")->assertNotFound();
    $this->putJson("{$this->base}/subscription", ['x' => 1])->assertNotFound();
    $this->deleteJson("{$this->base}/subscription")->assertNotFound();
});

it('refuse toute écriture invalide sans rien enregistrer', function (string $section, array $corps, string $champ): void {
    $this->actingAs($this->titulaire)->putJson("{$this->base}/{$section}", $corps)
        ->assertUnprocessable()->assertJsonValidationErrors([$champ]);

    expect(DB::table('organization_settings')->count())->toBe(0);
})->with([
    'clé hors liste blanche' => ['billing', [...REGLAGES_VALIDES['billing'], 'organization_id' => 'x'], 'organization_id'],
    'montant décimal' => ['billing', [...REGLAGES_VALIDES['billing'], 'payment_days' => 5.5], 'payment_days'],
    'entier en texte' => ['billing', [...REGLAGES_VALIDES['billing'], 'payment_days' => '10'], 'payment_days'],
    'délai hors bornes' => ['billing', [...REGLAGES_VALIDES['billing'], 'payment_days' => 91], 'payment_days'],
    'grâce négative' => ['billing', [...REGLAGES_VALIDES['billing'], 'grace_days' => -1], 'grace_days'],
    'taux hors liste' => ['billing', [...REGLAGES_VALIDES['billing'], 'late_rate_basis_points' => 750], 'late_rate_basis_points'],
    'booléen en texte' => ['billing', [...REGLAGES_VALIDES['billing'], 'auto_send_receipts' => 'oui'], 'auto_send_receipts'],
    'champ manquant' => ['billing', ['payment_days' => 10], 'grace_days'],
    'langue inconnue' => ['general', [...REGLAGES_VALIDES['general'], 'document_language' => 'de'], 'document_language'],
    'IBAN invalide' => ['general', [...REGLAGES_VALIDES['general'], 'iban' => 'pas-un-iban'], 'iban'],
    'BIC invalide' => ['general', [...REGLAGES_VALIDES['general'], 'bic' => 'AGRI'], 'bic'],
    'mode de provision inconnu' => ['charges', [...REGLAGES_VALIDES['charges'], 'provision_mode' => 'libre'], 'provision_mode'],
    'mois de régularisation hors bornes' => ['charges', [...REGLAGES_VALIDES['charges'], 'regularization_month' => 13], 'regularization_month'],
    'plafond de dépôt hors liste' => ['deposit', [...REGLAGES_VALIDES['deposit'], 'cap_months' => 3], 'cap_months'],
    'pénalité supérieure à 100 %' => ['deposit', [...REGLAGES_VALIDES['deposit'], 'late_penalty_basis_points' => 10001], 'late_penalty_basis_points'],
    'délai de restitution nul' => ['deposit', [...REGLAGES_VALIDES['deposit'], 'return_days_compliant' => 0], 'return_days_compliant'],
    'IRL actif sans année' => ['irl', [...REGLAGES_VALIDES['irl'], 'reference_year' => null], 'reference_year'],
    'IRL actif sans indice' => ['irl', [...REGLAGES_VALIDES['irl'], 'index_hundredths' => null], 'index_hundredths'],
    'indice décimal' => ['irl', [...REGLAGES_VALIDES['irl'], 'index_hundredths' => 145.27], 'index_hundredths'],
    'trimestre hors bornes' => ['irl', [...REGLAGES_VALIDES['irl'], 'reference_quarter' => 5], 'reference_quarter'],
    'événement inconnu' => ['notifications', [...REGLAGES_VALIDES['notifications'], 'events' => [...REGLAGES_VALIDES['notifications']['events'], 'spam' => true]], 'events'],
    'canal manquant' => ['notifications', [...REGLAGES_VALIDES['notifications'], 'channels' => ['email' => true, 'push' => true]], 'channels.in_app'],
    'délai de notification à trois chiffres' => ['notifications', [...REGLAGES_VALIDES['notifications'], 'due_days_before' => 100], 'due_days_before'],
]);

it('accepte une révision IRL désactivée sans année ni indice', function (): void {
    $this->actingAs($this->titulaire)
        ->putJson("{$this->base}/irl", ['enabled' => false, 'reference_quarter' => 1, 'reference_year' => null, 'index_hundredths' => null, 'notify_revisions' => true])
        ->assertOk()->assertJsonPath('data.values.reference_year', null);
});

it('normalise l\'IBAN et le BIC saisis avec des espaces ou en minuscules', function (): void {
    $this->actingAs($this->titulaire)
        ->putJson("{$this->base}/general", [...REGLAGES_VALIDES['general'], 'iban' => 'fr76 3000 6000 0112 3456 7890 189', 'bic' => 'agrifrpp'])
        ->assertOk()->assertJsonPath('data.values.iban', 'FR7630006000011234567890189')->assertJsonPath('data.values.bic', 'AGRIFRPP');
});

it('ne journalise jamais les valeurs, seulement la section et les noms de champs', function (): void {
    $this->actingAs($this->titulaire);
    $this->putJson("{$this->base}/general", REGLAGES_VALIDES['general'])->assertOk();
    $this->putJson("{$this->base}/general", [...REGLAGES_VALIDES['general'], 'document_language' => 'fr'])->assertOk();
    $this->putJson("{$this->base}/general", [...REGLAGES_VALIDES['general'], 'document_language' => 'fr'])->assertOk();
    $this->deleteJson("{$this->base}/general")->assertOk();

    $lignes = AuditLog::query()->whereIn('action', ['organizations.settings.updated', 'organizations.settings.reset'])->orderBy('occurred_at')->orderBy('id')->get();

    expect($lignes)->toHaveCount(3)
        ->and($lignes[0]->metadata['section'])->toBe('general')
        ->and($lignes[0]->metadata['fields'])->toEqualCanonicalizing(['document_language', 'bank_holder', 'iban', 'bic'])
        ->and($lignes[1]->metadata['fields'])->toBe(['document_language'])
        ->and($lignes[2]->action)->toBe('organizations.settings.reset')
        ->and($lignes[2]->metadata['sections'])->toBe(['general'])
        ->and($lignes[0]->actor_user_id)->toBe($this->titulaire->id);

    $json = json_encode($lignes->map->only(['metadata', 'changes'])->all(), JSON_THROW_ON_ERROR);
    expect($json)->not->toContain('FR76')->not->toContain('AGRIFRPP')->not->toContain('Mandat Sud');
});

it('stocke le contenu chiffré', function (): void {
    $this->actingAs($this->titulaire)->putJson("{$this->base}/general", REGLAGES_VALIDES['general'])->assertOk();

    $brut = (string) DB::table('organization_settings')->value('payload');

    expect($brut)->not->toBe('')->not->toContain('FR76')->not->toContain('Mandat Sud')
        ->and(D::dans($this->org, fn () => OrganizationSetting::query()->firstOrFail()->payload['iban']))->toBe('FR7630006000011234567890189');
});

it('limite le débit des écritures', function (): void {
    $this->actingAs($this->titulaire);

    foreach (range(1, 30) as $_) {
        $this->putJson("{$this->base}/billing", REGLAGES_VALIDES['billing'])->assertOk();
    }

    $this->putJson("{$this->base}/billing", REGLAGES_VALIDES['billing'])->assertStatus(429);
});

it('ne montre que les quatre derniers caractères de l\'IBAN aux rôles sans gestion d\'équipe', function (MemberRole $role, bool $masque): void {
    $this->actingAs($this->titulaire)->putJson("{$this->base}/general", REGLAGES_VALIDES['general'])->assertOk();

    $this->actingAs(D::membre($this->org, $role))
        ->getJson("{$this->base}/general")->assertOk()
        ->assertJsonPath('data.values.iban', $masque ? '•••• 0189' : 'FR7630006000011234567890189');
})->with([
    'titulaire' => [MemberRole::Owner, false],
    'administrateur' => [MemberRole::Admin, false],
    'gestionnaire' => [MemberRole::Manager, true],
    'comptable' => [MemberRole::Accountant, true],
]);
