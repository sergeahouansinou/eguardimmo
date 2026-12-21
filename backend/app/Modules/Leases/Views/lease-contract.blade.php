<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<title>Fiche du bail {{ $s['reference'] }}</title>
<style>
  @page { size: A4; margin: 20mm 18mm; }
  body { font: 10.5pt/1.45 Helvetica, Arial, sans-serif; color: #14202A; }
  h1 { font-size: 15pt; margin: 0 0 2mm; }
  h2 { font-size: 11pt; margin: 8mm 0 2mm; padding-bottom: 1mm; border-bottom: 0.4mm solid #14202A; }
  .sous-titre { color: #5F7176; margin: 0 0 4mm; }
  table { width: 100%; border-collapse: collapse; }
  td, th { padding: 1.4mm 2mm 1.4mm 0; vertical-align: top; text-align: left; border-bottom: 0.2mm solid #C9D1D3; }
  th { font-weight: normal; color: #5F7176; width: 42%; }
  .montant { text-align: right; white-space: nowrap; }
  .discret { color: #5F7176; font-size: 9pt; }
  .mention { margin-top: 12mm; font-size: 8.5pt; color: #5F7176; }
</style>
</head>
<body>
<h1>Fiche du bail {{ $s['reference'] }}</h1>
<p class="sous-titre">{{ $s['organization_name'] }} · {{ $s['status_label'] }}</p>

<h2>Cadre du bail</h2>
<table>
  <tr><th>Bailleur / gestionnaire</th><td>{{ $s['organization_name'] }}</td></tr>
  <tr><th>Régime</th><td>{{ $s['regime_label'] }}</td></tr>
  <tr><th>Juridiction</th><td>{{ $s['jurisdiction'] }}</td></tr>
  <tr><th>Début</th><td>{{ $s['starts_on'] }}</td></tr>
  <tr><th>Fin</th><td>{{ $s['ends_on'] ?? 'Sans terme fixé' }}</td></tr>
  <tr><th>Durée</th><td>{{ $s['duration_months'] }} mois</td></tr>
  <tr><th>Reconduction tacite</th><td>{{ $s['tacit_renewal'] ? 'Oui' : 'Non' }}</td></tr>
</table>

<h2>Paiement</h2>
<table>
  <tr><th>Périodicité</th><td>{{ $s['periodicity_label'] }}</td></tr>
  <tr><th>Échéance</th><td>Le {{ $s['due_day'] }} de chaque période, {{ $s['billing_label'] }}</td></tr>
  <tr><th>Mode de paiement</th><td>{{ $s['payment_method_label'] ?? 'Non précisé' }}</td></tr>
</table>

<h2>Lots loués</h2>
@forelse ($s['units'] as $lot)
  <p>
    <strong>{{ $lot['reference'] ?? '—' }}</strong>{{ $lot['property_name'] !== null ? ' · '.$lot['property_name'] : '' }}{{ $lot['is_main'] ? ' (lot principal)' : '' }}<br>
    @if ($lot['address'] !== '')
      {{ $lot['address'] }}<br>
    @endif
    <span class="discret">{{ $lot['period'] }}</span>
  </p>
@empty
  <p class="discret">Aucun lot rattaché.</p>
@endforelse

@foreach ($s['parties'] as $groupe)
  <h2>{{ $groupe['label'] }}</h2>
  <table>
    @foreach ($groupe['people'] as $personne)
      <tr><td>{{ $personne['name'] }}</td><td class="discret">{{ $personne['period'] }}</td></tr>
    @endforeach
  </table>
@endforeach

<h2>Loyer, charges et dépôt en vigueur</h2>
@if ($s['terms'] === [])
  <p class="discret">Aucune composante en vigueur.</p>
@else
  <table>
    @foreach ($s['terms'] as $terme)
      <tr>
        <td>{{ $terme['label'] }}@if ($terme['indexed']) <span class="discret">(indexé)</span>@endif</td>
        <td class="montant">{{ $terme['amount'] }}@if ($terme['vat'] !== null) <span class="discret">TVA {{ $terme['vat'] }}</span>@endif</td>
      </tr>
    @endforeach
  </table>
@endif

@if ($s['signature'] !== null)
  <h2>Signature</h2>
  <p>{{ $s['signature'] }}</p>
@endif

<p class="mention">Fiche de synthèse générée le {{ $s['generated_on'] }} à partir des données du bail. Elle ne remplace pas le contrat signé par les parties.</p>
</body>
</html>
