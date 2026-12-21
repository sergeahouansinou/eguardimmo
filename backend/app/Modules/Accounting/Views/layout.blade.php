<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<title>@yield('titre')</title>
<style>
  @page { size: A4; margin: 14mm 10mm; }
  body { font: 8.5pt/1.35 Helvetica, Arial, sans-serif; color: #14202A; }
  h1 { font-size: 15pt; margin: 0 0 2mm; color: #145A6B; }
  .sous-titre { margin: 0 0 1mm; font-size: 9pt; color: #334349; }
  .edition { margin: 0 0 5mm; font-size: 8pt; color: #5F7176; }
  table { width: 100%; border-collapse: collapse; }
  thead { display: table-header-group; }
  tr { page-break-inside: avoid; }
  th { background: #0B2E38; color: #fff; text-align: left; padding: 1.4mm 1.6mm; font-size: 7.5pt; text-transform: uppercase; }
  td { padding: 1.2mm 1.6mm; border-bottom: 1px solid #DDE4E5; vertical-align: top; }
  .n { text-align: right; white-space: nowrap; }
  tr.titre td { background: #EAF1F2; font-weight: bold; color: #145A6B; border-bottom: 1px solid #145A6B; }
  tr.total td { font-weight: bold; border-top: 1.5px solid #145A6B; }
  .mention { margin-top: 6mm; font-size: 7.5pt; color: #5F7176; }
</style>
</head>
<body>
@yield('corps')
</body>
</html>
