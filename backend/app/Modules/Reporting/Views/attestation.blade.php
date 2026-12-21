@extends('reporting::layout')
@php
    $devise = (string) $s['currency'];
    $m = fn (int $montant): string => \App\Modules\Reporting\Support\MoneyText::format($montant, $devise);
    $jour = fn (string $d): string => \Carbon\CarbonImmutable::parse($d)->format('d/m/Y');
    $adresse = fn (?array $a): string => $a === null ? '' : trim(implode(', ', array_filter([$a['line1'] ?? null, $a['line2'] ?? null, trim(($a['postal_code'] ?? '').' '.($a['city'] ?? ''))])));
    $loyer = $s['kind'] === 'rent';
    $locataires = implode(', ', array_map(fn (array $t): string => $t['name'], $s['tenants']));
    $modes = ['transfer' => 'Virement', 'cheque' => 'Chèque', 'cash' => 'Espèces', 'direct_debit' => 'Prélèvement', 'card' => 'Carte bancaire'];
@endphp
@section('titre', ($loyer ? 'Attestation de loyer ' : 'Attestation de domicile ').$s['number'])
@section('corps')
<div class="entete">
  <div>
    <strong>{{ $s['issuer']['legal_name'] }}</strong><br>
    {{ $adresse($s['issuer']['address'] ?? null) }}<br>
    @if (! empty($s['issuer']['siren'])) SIREN {{ $s['issuer']['siren'] }}<br>@endif
    @if (! empty($s['issuer']['professional_card_number'])) Carte professionnelle {{ $s['issuer']['professional_card_number'] }}@endif
  </div>
  <div>
    Attestation n° <strong>{{ $s['number'] }}</strong><br>
    Émise le {{ $jour($s['issued_on']) }}
  </div>
</div>
<h1>{{ $loyer ? 'Attestation de loyer' : 'Attestation de domicile' }}</h1>
<div class="bloc">
  Nous, <strong>{{ $s['issuer']['legal_name'] }}</strong>, attestons que
  <strong>{{ $locataires }}</strong>
  @if ($loyer)
    @if ($s['unit'] !== null) occupe le logement {{ $s['unit']['reference'] }} ({{ $s['unit']['property_name'] }}, {{ $adresse($s['unit']['address']) }}) @endif
    au titre du bail {{ $s['lease']['reference'] }} et s'est acquitté du loyer et des charges
    du {{ $jour($s['period']['start']) }} au {{ $jour($s['period']['end']) }}, pour les sommes ci-dessous.
  @else
    réside
    @if ($s['unit'] !== null) au {{ $adresse($s['unit']['address']) }} ({{ $s['unit']['property_name'] }}, logement {{ $s['unit']['reference'] }}) @endif
    au titre du bail {{ $s['lease']['reference'] }}, en vigueur depuis le {{ $jour($s['lease']['starts_on']) }}, à la date du {{ $jour($s['as_of']) }}.
  @endif
</div>
@if ($loyer)
<table>
  <thead><tr><th>Période</th><th>Reçu le</th><th>Mode</th><th class="n">Loyer</th><th class="n">Charges</th><th class="n">Total</th></tr></thead>
  <tbody>
  @foreach ($s['payments'] as $p)
    <tr>
      <td>{{ $jour($p['period_start']) }} – {{ $jour($p['period_end']) }}</td>
      <td>{{ $jour($p['received_on']) }}</td>
      <td>{{ $modes[$p['method']] ?? $p['method'] }}</td>
      <td class="n">{{ $m($p['rent']) }}</td>
      <td class="n">{{ $m($p['charges']) }}</td>
      <td class="n">{{ $m($p['total']) }}</td>
    </tr>
  @endforeach
    <tr class="total"><td colspan="3">Total encaissé</td><td class="n">{{ $m($s['totals']['rent']) }}</td><td class="n">{{ $m($s['totals']['charges']) }}</td><td class="n">{{ $m($s['totals']['total']) }}</td></tr>
  </tbody>
</table>
@endif
<p class="mention">Attestation établie pour servir et valoir ce que de droit. Elle ne vaut pas quittance de loyer.</p>
@endsection
