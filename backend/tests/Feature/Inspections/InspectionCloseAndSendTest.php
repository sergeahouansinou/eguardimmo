<?php

declare(strict_types=1);

use App\Modules\Inspections\Mail\InspectionReportMail;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\RateLimiter;
use Tests\Feature\Inspections\InspectionsRecordingContext as I;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Tenant\TenantContext as T;
use Tests\Feature\Tenant\TenantWriteContext as W;

beforeEach(function (): void {
    I::monde($this);
});

it('refuse la clôture sans élément, déjà clôturée ou sur une version périmée', function (): void {
    $id = (string) I::brouillon($this)->assertCreated()->json('data.id');

    I::cloturer($this, $id)->assertConflict()->assertJsonPath('code', 'inspection_not_closable');

    I::element($this, $id)->assertCreated();
    I::cloturer($this, $id, ['lock_version' => 9])->assertConflict()->assertJsonPath('code', 'inspection_stale_version');
    I::cloturer($this, $id)->assertOk();
    I::cloturer($this, $id, ['lock_version' => 2])->assertConflict()->assertJsonPath('code', 'inspection_not_in_progress');

    expect(DB::table('inspections')->value('lock_version'))->toBe(2)->and(DB::table('stored_files')->count())->toBe(1);
});

it('valide la clôture : signataires, refus, date, client, fichiers', function (): void {
    $id = I::pret($this);
    $signe = ['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10', 'outcome' => 'signed'];

    I::cloturer($this, $id, ['lock_version' => null])->assertUnprocessable()->assertJsonValidationErrors('lock_version');
    I::cloturer($this, $id, ['signatories' => []])->assertUnprocessable()->assertJsonValidationErrors('signatories');
    I::cloturer($this, $id, ['signatories' => array_fill(0, 11, $signe)])->assertUnprocessable()->assertJsonValidationErrors('signatories');
    I::cloturer($this, $id, ['signatories' => [[...$signe, 'date' => '2026-11-17']]])->assertUnprocessable()->assertJsonValidationErrors('signatories.0.date');
    I::cloturer($this, $id, ['signatories' => [[...$signe, 'outcome' => 'maybe']]])->assertUnprocessable()->assertJsonValidationErrors('signatories.0.outcome');
    I::cloturer($this, $id, ['signatories' => [[...$signe, 'outcome' => 'refused']]])->assertUnprocessable()->assertJsonValidationErrors('signatories.0.refusal_reason');
    I::cloturer($this, $id, ['signatories' => [[...$signe, 'outcome' => 'refused', 'refusal_reason' => 'x']]])->assertUnprocessable()->assertJsonValidationErrors('signatories.0.refusal_reason');
    I::cloturer($this, $id, ['signatories' => [[...$signe, 'refusal_reason' => 'Un motif sans refus']]])->assertUnprocessable()->assertJsonValidationErrors('signatories.0.refusal_reason');
    I::cloturer($this, $id, ['client' => ['first_name' => 'Awa', 'last_name' => 'Diallo', 'email' => 'pas-un-courriel']])->assertUnprocessable()->assertJsonValidationErrors('client.email');
    I::cloturer($this, $id, ['client' => ['first_name' => 'Awa', 'email' => 'awa@example.test']])->assertUnprocessable()->assertJsonValidationErrors('client.last_name');
    I::cloturer($this, $id, ['client' => null])->assertUnprocessable()->assertJsonValidationErrors('client');
    I::cloturer($this, $id, ['file' => UploadedFile::fake()->image('plan.png')])->assertUnprocessable()->assertJsonValidationErrors('file');
    I::cloturer($this, $id, ['file' => null])->assertUnprocessable()->assertJsonValidationErrors('file');
    I::cloturer($this, $id, ['identity_photo' => W::pdf('piece.pdf')])->assertUnprocessable()->assertJsonValidationErrors('identity_photo');

    expect(DB::table('inspections')->value('stored_file_id'))->toBeNull();

    I::cloturer($this, $id, ['signatories' => [$signe]])->assertOk()->assertJsonPath('data.has_identity_document', false);
});

it('compte les signataires qui ont signé, refus exclus, et filtre selon l\'issue côté locataire', function (): void {
    $id = I::pret($this);
    I::cloturer($this, $id, ['signatories' => [
        ['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10', 'outcome' => 'refused', 'refusal_reason' => 'Absent à la clôture'],
    ]])->assertOk();

    $ligne = I::envoyer($this, 'get', '/reporting/inspections')->assertOk()->json('data.0');
    expect($ligne['signatories'])->toBe(0)->and($ligne['state'])->toBe('unsigned');

    I::envoyer($this, 'post', "/inspections/{$id}/publish")->assertOk();
    expect(T::comme($this, $this->w['moi']['user'])->getJson("/api/v1/tenant/inspections/{$id}")->assertOk()->json('data.signatories'))->toBe([]);
});

it('envoie le rapport par e-mail en file, sans garder l\'adresse', function (): void {
    Mail::fake();
    $id = I::pret($this);
    I::cloturer($this, $id)->assertOk();

    I::envoyer($this, 'post', "/inspections/{$id}/send", ['email' => 'awa@example.test'])->assertStatus(202)->assertExactJson(['data' => ['sent' => true]]);

    Mail::assertQueued(InspectionReportMail::class, fn (InspectionReportMail $m): bool => $m->hasTo('awa@example.test') && $m->reference === 'INS-000001' && ! $m->sortie);
    $audit = DB::table('audit_logs')->where('action', 'inspections.inspection.sent')->first();
    expect($audit)->not->toBeNull()
        ->and((string) json_encode(DB::table('audit_logs')->pluck('metadata')->all()))->not->toContain('awa@example.test')
        ->and(json_decode((string) $audit->metadata, true))->toHaveKey('recipient_hmac');
});

it('rend le courriel avec la référence et le PDF en pièce jointe', function (): void {
    $id = I::pret($this);
    I::cloturer($this, $id)->assertOk();
    $fichier = DB::table('inspections')->value('stored_file_id');
    $courriel = new InspectionReportMail('Agence du Port', 'INS-000001', true, $this->org->id, $fichier);

    $courriel->assertSeeInText('INS-000001');
    $courriel->assertSeeInText('de sortie');
    expect($courriel->envelope()->subject)->toBe('État des lieux INS-000001 de Agence du Port')
        ->and($courriel->attachments())->toHaveCount(1);
});

it('refuse l\'envoi sans PDF, avec une adresse invalide, sans droit ou hors organisation', function (): void {
    Mail::fake();
    $brouillon = I::pret($this);

    I::envoyer($this, 'post', "/inspections/{$brouillon}/send", ['email' => 'awa@example.test'])->assertConflict()->assertJsonPath('code', 'inspection_report_unavailable');

    I::cloturer($this, $brouillon)->assertOk();
    I::envoyer($this, 'post', "/inspections/{$brouillon}/send", ['email' => 'pas-un-courriel'])->assertUnprocessable()->assertJsonValidationErrors('email');
    I::envoyer($this, 'post', "/inspections/{$brouillon}/send", [])->assertUnprocessable();
    I::envoyer($this, 'post', "/inspections/{$brouillon}/send", ['email' => 'awa@example.test'], $this->w['accountant'])->assertForbidden();
    $autre = T::organisation('Immo Loire');
    I::envoyer($this, 'post', "/inspections/{$brouillon}/send", ['email' => 'awa@example.test'], L::titulaire($autre), $autre)->assertNotFound();
    auth()->forgetGuards();
    $this->postJson(I::url($this, "/inspections/{$brouillon}/send"), ['email' => 'awa@example.test'])->assertUnauthorized();

    Mail::assertNothingQueued();
});

it('limite l\'envoi à dix par heure et par utilisateur', function (): void {
    Mail::fake();
    $id = I::pret($this);
    I::cloturer($this, $id)->assertOk();
    RateLimiter::clear('inspections-envoi');

    foreach (range(1, 10) as $i) {
        I::envoyer($this, 'post', "/inspections/{$id}/send", ['email' => "awa{$i}@example.test"])->assertStatus(202);
    }

    I::envoyer($this, 'post', "/inspections/{$id}/send", ['email' => 'awa11@example.test'])->assertStatus(429);
    Mail::assertQueuedCount(10);
});

it('fige signataires, date et auteur d\'un état clôturé, pas ses notes', function (): void {
    $id = I::pret($this);
    I::cloturer($this, $id)->assertOk();
    $avant = DB::table('inspections')->first();
    $efface = [['name' => 'Locataire Test', 'capacity' => 'Locataire', 'date' => '2026-11-10']];

    foreach ([['signatories' => $efface], ['signatories' => []], ['performed_on' => '2026-11-01'], ['performed_by' => 'agent']] as $changement) {
        I::envoyer($this, 'patch', "/inspections/{$id}", ['lock_version' => 2, ...$changement])->assertConflict()->assertJsonPath('code', 'inspection_closed');
    }

    $apres = DB::table('inspections')->first();
    expect($apres->lock_version)->toBe(2)
        ->and($apres->performed_on)->toBe($avant->performed_on)
        ->and(I::envoyer($this, 'get', "/inspections/{$id}")->assertOk()->json('data.signatories.1.outcome'))->toBe('refused');

    I::envoyer($this, 'patch', "/inspections/{$id}", ['lock_version' => 2, 'notes' => 'Relecture'])->assertOk()->assertJsonPath('data.lock_version', 3);
});

it('laisse corriger les signataires d\'un PDF réalisé hors application, sans date future', function (): void {
    $signe = ['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10'];
    $id = (string) I::brouillon($this, ['file' => W::pdf('edl.pdf'), 'signatories' => [$signe]])->assertCreated()->json('data.id');
    $demain = now()->addDay()->toDateString();

    I::envoyer($this, 'patch', "/inspections/{$id}", ['lock_version' => 1, 'signatories' => [[...$signe, 'date' => $demain]]])
        ->assertUnprocessable()->assertJsonValidationErrors('signatories.0.date');
    I::brouillon($this, ['file' => W::pdf('autre.pdf'), 'signatories' => [[...$signe, 'date' => $demain]]])
        ->assertUnprocessable()->assertJsonValidationErrors('signatories.0.date');

    I::envoyer($this, 'patch', "/inspections/{$id}", ['lock_version' => 1, 'signatories' => [[...$signe, 'name' => 'Awa Diallo']], 'performed_on' => '2026-11-09'])
        ->assertOk()->assertJsonPath('data.signatories.0.name', 'Awa Diallo');
});
