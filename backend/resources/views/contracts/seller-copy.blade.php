<!DOCTYPE html>
<html lang="{{ $agreement->locale === 'kea' ? 'pt-GW' : $agreement->locale }}">
<head>
<meta charset="utf-8">
<title>{{ $title }}</title>
<style>
  @page { margin: 22mm 18mm 20mm; }
  body { font-family: 'DejaVu Sans', sans-serif; font-size: 9.5pt; line-height: 1.45; color: #1d2329; }
  .brand { color: #0b7a4b; font-size: 16pt; font-weight: bold; margin: 0; }
  .meta { color: #56626d; font-size: 8.5pt; margin: 2px 0 14px; }
  h1 { font-size: 13pt; margin: 0 0 10px; }
  h2 { font-size: 10.5pt; margin: 14px 0 4px; color: #0b7a4b; }
  p { margin: 0 0 6px; }
  ul { margin: 0 0 6px 16px; padding: 0; }
  li { margin: 0 0 3px; }
  .sign { margin-top: 18px; border: 1.5px solid #0b7a4b; border-radius: 6px; padding: 10px 12px; page-break-inside: avoid; }
  .sign h2 { margin-top: 0; }
  .sign table { width: 100%; border-collapse: collapse; }
  .sign td { padding: 3px 0; vertical-align: top; }
  .sign td.k { width: 36%; color: #56626d; }
  .mono { font-family: 'DejaVu Sans Mono', monospace; font-size: 7.5pt; word-break: break-all; }
  .foot { margin-top: 10px; color: #56626d; font-size: 8pt; }
</style>
</head>
<body>
  <p class="brand">Kumpra</p>
  <p class="meta">{{ $l('copy_of') }} · {{ $l('version') }} {{ $agreement->version }} · {{ $agreement->shop->name }}</p>
  <h1>{{ $title }}</h1>
  {!! $body !!}
  <div class="sign">
    <h2>{{ $l('signature_title') }}</h2>
    <table>
      <tr><td class="k">{{ $l('signer') }}</td><td><strong>{{ $agreement->signer_name }}</strong></td></tr>
      <tr><td class="k">{{ $l('shop') }}</td><td>{{ $agreement->shop->name }} ({{ $agreement->shop->neighborhood }})</td></tr>
      <tr><td class="k">{{ $l('phone') }}</td><td>{{ $agreement->phone }}</td></tr>
      <tr><td class="k">{{ $l('accepted_at') }}</td><td>{{ $agreement->accepted_at->clone()->setTimezone(config('kumpra.dashboard.timezone'))->format('d/m/Y H:i') }} (Bissau)</td></tr>
      <tr><td class="k">{{ $l('language') }}</td><td>{{ $l('lang_'.$agreement->locale) }}</td></tr>
      <tr><td class="k">{{ $l('ip') }}</td><td>{{ $agreement->ip ?? '—' }}</td></tr>
      <tr><td class="k">{{ $l('fingerprint') }}</td><td class="mono">SHA-256 {{ $agreement->body_sha256 }}</td></tr>
    </table>
    <p class="foot">{{ $l('signature_note') }}</p>
  </div>
</body>
</html>
