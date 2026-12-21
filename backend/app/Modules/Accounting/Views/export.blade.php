@extends('accounting::layout')

@section('titre', $titre)

@section('corps')
<h1>{{ $titre }}</h1>
@foreach ($sousTitres as $sousTitre)
<p class="sous-titre">{{ $sousTitre }}</p>
@endforeach
<p class="edition">Édité le {{ $edite }}</p>

<table>
  <thead>
    <tr>
      @foreach ($colonnes as $indice => $colonne)
      <th @class(['n' => $numeriques[$indice]])>{{ $colonne }}</th>
      @endforeach
    </tr>
  </thead>
  <tbody>
    @foreach ($lignes as $ligne)
    @if ($ligne['genre'] === 'heading')
    <tr class="titre"><td colspan="{{ count($colonnes) }}">{{ $ligne['cellules'][0] ?? '' }}</td></tr>
    @else
    <tr @class(['total' => $ligne['genre'] === 'summary'])>
      @foreach ($ligne['cellules'] as $indice => $cellule)
      <td @class(['n' => $numeriques[$indice] ?? false])>{{ $cellule }}</td>
      @endforeach
    </tr>
    @endif
    @endforeach
  </tbody>
</table>

<p class="mention">Document généré par eGuardImmo à partir du grand livre. Les montants sont exprimés dans la devise indiquée en en-tête.</p>
@endsection
