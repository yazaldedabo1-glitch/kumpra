<?php

namespace App\Services;

use App\Models\SellerAgreement;
use App\Models\Shop;
use App\Models\User;
use Dompdf\Dompdf;
use Dompdf\Options;
use Illuminate\Support\Str;

/**
 * Contrat vendeur : texte de la version en vigueur (pt, kea, fr), acceptation et copie PDF.
 * Les textes sont dans resources/contracts/seller/{version}/{locale}.md.
 */
class SellerContractService
{
    public function version(): string
    {
        return config('kumpra.seller_contract.version');
    }

    /** @return array<int, string> */
    public function locales(): array
    {
        return config('kumpra.locales');
    }

    /**
     * Texte d'une langue, avec la commission de la boutique (ou celle par défaut).
     *
     * @return array{title: string, body: string}
     */
    public function text(string $locale, ?Shop $shop = null): array
    {
        $path = resource_path("contracts/seller/{$this->version()}/{$locale}.md");
        abort_unless(is_file($path), 404);

        $bps = $shop?->commission_bps ?? config('kumpra.orders.default_commission_bps');
        $markdown = strtr(trim(str_replace("\r\n", "\n", file_get_contents($path))), [
            '{company}' => config('kumpra.seller_contract.company'),
            '{commission}' => rtrim(rtrim(number_format($bps / 100, 2, ',', ''), '0'), ','),
            '{confirm_hours}' => (string) config('kumpra.seller_contract.confirm_hours'),
        ]);

        // la première ligne « # Titre » devient le titre, le reste le corps
        [$first, $rest] = array_pad(explode("\n", $markdown, 2), 2, '');

        return str_starts_with($first, '# ')
            ? ['title' => substr($first, 2), 'body' => trim($rest)]
            : ['title' => '', 'body' => $markdown];
    }

    /** Enregistre l'acceptation ; accepter deux fois la même version renvoie la première. */
    public function accept(Shop $shop, User $user, string $locale, string $signerName, ?string $ip, ?string $userAgent, ?string $channel): SellerAgreement
    {
        $existing = $shop->agreements()->where('version', $this->version())->first();
        if ($existing) {
            return $existing;
        }

        $text = $this->text($locale, $shop);
        $body = '# '.$text['title']."\n\n".$text['body'];

        return $shop->agreements()->create([
            'user_id' => $user->id,
            'version' => $this->version(),
            'locale' => $locale,
            'signer_name' => $signerName,
            'phone' => $user->phone,
            'body' => $body,
            'body_sha256' => hash('sha256', $body),
            'ip' => $ip,
            'user_agent' => $userAgent ? Str::limit($userAgent, 250, '') : null,
            'channel' => $channel,
            'accepted_at' => now(),
        ]);
    }

    /** Copie PDF du contrat accepté : texte exact lu, puis le bloc de signature électronique. */
    public function pdf(SellerAgreement $agreement): string
    {
        $agreement->loadMissing('shop');
        [$first, $rest] = array_pad(explode("\n", $agreement->body, 2), 2, '');

        $html = view('contracts.seller-copy', [
            'agreement' => $agreement,
            'title' => str_starts_with($first, '# ') ? substr($first, 2) : '',
            'body' => Str::markdown(str_starts_with($first, '# ') ? $rest : $agreement->body, ['html_input' => 'escape']),
            'l' => fn (string $key) => __('contracts.'.$key, [], $agreement->locale),
        ])->render();

        $options = new Options;
        $options->setIsRemoteEnabled(false);
        $options->setDefaultFont('DejaVu Sans');
        $options->setChroot(resource_path());
        $dompdf = new Dompdf($options);
        $dompdf->loadHtml($html, 'UTF-8');
        $dompdf->setPaper('A4');
        $dompdf->render();

        return $dompdf->output();
    }

    public function filename(SellerAgreement $agreement): string
    {
        return 'kumpra-contrato-'.Str::slug($agreement->shop->name ?: 'loja').'-'.$agreement->version.'.pdf';
    }
}
