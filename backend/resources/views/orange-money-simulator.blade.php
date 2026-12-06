<!DOCTYPE html>
<html lang="pt">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="robots" content="noindex">
  <title>Orange Money (simulação)</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #f4f4f4; margin: 0; padding: 24px; color: #1e1e1e; }
    .card { max-width: 380px; margin: 0 auto; background: #fff; border-radius: 12px; padding: 24px; border-top: 6px solid #ff7900; }
    .tag { background: #fff1c2; padding: 4px 8px; border-radius: 6px; font-size: 12px; }
    .amount { font-size: 28px; font-weight: 800; margin: 12px 0; }
    button { width: 100%; padding: 14px; border: 0; border-radius: 10px; font-size: 16px; font-weight: 700; margin-top: 10px; cursor: pointer; }
    .pay { background: #ff7900; color: #fff; }
    .no { background: #eee; color: #1e1e1e; }
    .done { padding: 12px; border-radius: 10px; background: #e3f0ea; color: #0a5039; font-weight: 700; }
    .fail { background: #f6ded7; color: #b4472a; }
  </style>
</head>
<body>
  <div class="card">
    <span class="tag">Simulação · nenhum dinheiro real</span>
    <h1>Orange Money</h1>
    <p>Kumpra · encomenda {{ $reference }}</p>
    <div class="amount">{{ number_format($payment->amount, 0, ',', ' ') }} FCFA</div>
    @if ($payment->status->value === 'pending')
      <form method="post" action="{{ url('/simulador/orange-money/'.$token) }}">
        @csrf
        <button class="pay" name="result" value="pay">Pagar</button>
        <button class="no" name="result" value="refuse">Recusar</button>
      </form>
    @elseif ($payment->status->value === 'paid')
      <p class="done">Pagamento aceite. Pode voltar à app Kumpra.</p>
    @else
      <p class="done fail">Pagamento recusado. A encomenda foi cancelada.</p>
    @endif
  </div>
</body>
</html>
