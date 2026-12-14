<?php

declare(strict_types=1);

use App\Modules\Leases\Events\LeaseInsuranceReminded;
use App\Modules\Organizations\Enums\MemberRole;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Str;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Properties\PropertiesContext as P;
use Tests\Feature\Rent\RentContext as C;

beforeEach(function (): void {
    C::preparer($this);
    $this->org = C::organisation();
    $this->a = C::bail($this->org)['bail'];
    $this->b = C::bail($this->org)['bail'];
    $this->brouillon = L::bail($this->org);
    $this->url = "/api/v1/org/{$this->org->id}/insurance-reminders";
    $this->actingAs(L::titulaire($this->org));
});

it('réclame les attestations de plusieurs baux et écarte avec leur motif ceux déjà relancés ou non signés', function (): void {
    Event::fake([LeaseInsuranceReminded::class]);

    $this->postJson($this->url, ['lease_ids' => [$this->a->id]])->assertAccepted()->assertJsonPath('data', ['sent' => [$this->a->id], 'skipped' => []]);
    $this->postJson($this->url, ['lease_ids' => [$this->a->id, $this->b->id, $this->brouillon->id]])->assertAccepted()->assertJsonPath('data', [
        'sent' => [$this->b->id],
        'skipped' => [
            ['lease_id' => $this->a->id, 'code' => 'insurance_reminder_too_soon'],
            ['lease_id' => $this->brouillon->id, 'code' => 'insurance_submission_not_allowed'],
        ],
    ]);

    expect(DB::table('lease_insurance_reminders')->count())->toBe(2);
    Event::assertDispatchedTimes(LeaseInsuranceReminded::class, 2);
});

it('n\'envoie rien si un identifiant est inconnu ou d\'une autre organisation', function (): void {
    $autre = C::organisation(nom: 'Autre agence');
    $etranger = C::bail($autre)['bail'];
    $this->actingAs(L::titulaire($this->org));

    foreach ([(string) Str::uuid7(), $etranger->id] as $inconnu) {
        $this->postJson($this->url, ['lease_ids' => [$this->a->id, $inconnu]])->assertNotFound()->assertJsonPath('code', 'lease_not_found');
    }

    expect(DB::table('lease_insurance_reminders')->count())->toBe(0);
});

it('valide la liste', function (): void {
    foreach ([[], ['lease_ids' => []], ['lease_ids' => ['x']], ['lease_ids' => [$this->a->id, $this->a->id]], ['lease_ids' => array_map(fn (): string => (string) Str::uuid7(), range(1, 101))]] as $corps) {
        $this->postJson($this->url, $corps)->assertUnprocessable();
    }
});

it('exige un jeton, un rôle d\'équipe et la bonne organisation', function (): void {
    $autre = C::organisation(nom: 'Autre agence');
    auth()->forgetGuards();
    $this->postJson($this->url, ['lease_ids' => [$this->a->id]])->assertUnauthorized();

    P::changerDeCompte($this, L::membre($this->org, MemberRole::Accountant));
    $this->postJson($this->url, ['lease_ids' => [$this->a->id]])->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    P::changerDeCompte($this, L::titulaire($autre));
    $this->postJson($this->url, ['lease_ids' => [$this->a->id]])->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    expect(DB::table('lease_insurance_reminders')->count())->toBe(0);
});
