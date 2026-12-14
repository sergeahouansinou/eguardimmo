<?php

declare(strict_types=1);

namespace Tests\Feature\Reporting;

use App\Modules\Accounting\Data\EntryData;
use App\Modules\Accounting\Data\LineData;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\Journal;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\PublicApi\Ledger;
use App\Modules\Leases\Models\Lease;
use App\Modules\Mandates\Models\Mandate;
use App\Modules\Mandates\Models\MandateTerm;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Parties\Models\Party;
use App\Modules\Properties\Models\Unit;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use Money\Money;
use Tests\Feature\Invoicing\InvoicingContext as I;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\OwnerFunds\OwnerFundsContext as F;
use Tests\Feature\Rent\RentContext as C;

final class AgencyMandatesContext
{
    /**
     * Au 16/11/2026 : un mandant avec un bail de 650 € + 50 €, sous mandat à 7 % des loyers et charges ; novembre est appelé,
     * 400 € sont encaissés et 300 € restent dus depuis le 05/11 ; les fonds des mandants sont actifs.
     *
     * @return array{org: Organization, bail: Lease, lot: Unit, mandant: Party, mandat: Mandate}
     */
    public static function agence(object $test): array
    {
        C::preparer($test);
        config(['invoicing.gotenberg.url' => 'http://gotenberg.test']);
        $org = C::organisation();
        I::identite($org);
        ['bail' => $bail, 'lot' => $lot] = C::bail($org, ['starts_on' => '2026-11-01']);
        $mandant = L::dans($org, fn (): Party => Party::factory()->create(['first_name' => 'Marc', 'last_name' => 'Chevalier', 'display_name' => 'Marc Chevalier']));
        $mandat = self::mandat($org, $lot, $mandant, ['reference' => 'M-2026-00001']);
        F::compte($org, $mandant->id);
        L::dans($org, fn () => app(Ledger::class)->activateOwnerFunds(CarbonImmutable::parse('2026-01-01')));
        C::emises($org, $bail, $test);
        C::payer($test, $org, $bail, 40000)->assertCreated();

        return ['org' => $org, 'bail' => $bail, 'lot' => $lot, 'mandant' => $mandant, 'mandat' => $mandat];
    }

    /**
     * @param  array<string, mixed>  $attributs
     */
    public static function mandat(Organization $org, Unit $lot, Party $mandant, array $attributs = []): Mandate
    {
        $mandat = M::actif($org, $lot, $mandant, $attributs);
        L::dans($org, fn () => MandateTerm::query()->where('mandate_id', $mandat->id)->update(['fee_base' => 'rent_and_charges']));

        return $mandat;
    }

    public static function partie(Organization $org, string $prenom, string $nom): Party
    {
        return L::dans($org, fn (): Party => Party::factory()->create(['first_name' => $prenom, 'last_name' => $nom, 'display_name' => "{$prenom} {$nom}"]));
    }

    public static function depot(Organization $org, Lease $bail, int $centimes): void
    {
        L::dans($org, fn () => app(Ledger::class)->post(new EntryData(
            Journal::Deposits,
            CarbonImmutable::parse('2026-11-01'),
            'Dépôt de garantie reçu',
            SourceType::Deposit,
            (string) Str::uuid7(),
            'test:depot:'.$bail->id,
            [
                LineData::debit(AccountRole::Bank, Money::EUR($centimes), $bail->id),
                LineData::credit(AccountRole::SecurityDeposits, Money::EUR($centimes), $bail->id),
            ],
        )));
    }

    public static function url(Organization $org, string $chemin): string
    {
        return "/api/v1/org/{$org->id}/reporting{$chemin}";
    }
}
