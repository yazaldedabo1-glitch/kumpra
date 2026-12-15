<?php

namespace App\Services;

use App\Models\Category;
use App\Models\Product;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;
use Throwable;

/**
 * Import de produits depuis un tableur enregistré en CSV (Excel : « CSV UTF-8 »).
 * Une ligne = une variante ; les lignes qui portent le même nom de produit forment un seul produit.
 * Colonnes reconnues en portugais, français ou anglais (voir HEADERS) ; séparateur ; , ou tabulation.
 */
class ProductImport
{
    public const MAX_ROWS = 500;

    /** En-tête normalisé → champ. */
    private const HEADERS = [
        'nome' => 'name', 'name' => 'name', 'nom' => 'name', 'produto' => 'name', 'produit' => 'name', 'product' => 'name',
        'categoria' => 'category', 'category' => 'category', 'categorie' => 'category',
        'descricao' => 'description', 'description' => 'description',
        'variante' => 'variante', 'variant' => 'variante', 'modelo' => 'variante', 'modele' => 'variante', 'model' => 'variante',
        'cor' => 'cor', 'color' => 'cor', 'couleur' => 'cor',
        'tamanho' => 'tamanho', 'size' => 'tamanho', 'taille' => 'tamanho',
        'preco' => 'price', 'price' => 'price', 'prix' => 'price',
        'preco_antigo' => 'compare_at_price', 'preco_riscado' => 'compare_at_price', 'ancien_prix' => 'compare_at_price', 'prix_barre' => 'compare_at_price', 'compare_at_price' => 'compare_at_price', 'old_price' => 'compare_at_price',
        'stock' => 'stock', 'estoque' => 'stock', 'quantidade' => 'stock', 'quantite' => 'stock', 'quantity' => 'stock',
        'fotos' => 'photos', 'foto' => 'photos', 'photos' => 'photos', 'photo' => 'photos', 'images' => 'photos', 'image' => 'photos',
    ];

    /** Attributs de variante, dans l'ordre d'affichage. */
    private const ATTRIBUTES = ['variante', 'cor', 'tamanho'];

    /**
     * @return array{products: list<array{line: int, name: string, category_id: int, description: ?string, photos: list<string>, variants: list<array<string, mixed>>}>, errors: list<array{line: int, message: string}>}
     */
    public function parse(string $content): array
    {
        $content = preg_replace('/^\xEF\xBB\xBF/', '', $content) ?? '';
        if (! mb_check_encoding($content, 'UTF-8')) {
            $content = mb_convert_encoding($content, 'UTF-8', 'Windows-1252'); // CSV « ordinaire » d'Excel
        }
        $lines = preg_split('/\r\n|\r|\n/', trim($content)) ?: [];
        if (count($lines) < 2) {
            return ['products' => [], 'errors' => [['line' => 1, 'message' => __('catalog.import_empty')]]];
        }

        $delimiter = $this->delimiter($lines[0]);
        $headers = array_map(fn ($h) => self::HEADERS[$this->normalize($h)] ?? null, str_getcsv($lines[0], $delimiter));
        $missing = array_diff(['name', 'category', 'price', 'stock'], $headers);
        if ($missing) {
            return ['products' => [], 'errors' => [['line' => 1, 'message' => __('catalog.import_missing_columns', ['columns' => implode(', ', $missing)])]]];
        }
        if (count($lines) - 1 > self::MAX_ROWS) {
            return ['products' => [], 'errors' => [['line' => 1, 'message' => __('catalog.import_too_many', ['max' => self::MAX_ROWS])]]];
        }

        $categories = $this->categories();
        $products = [];
        $errors = [];
        foreach (array_slice($lines, 1) as $i => $raw) {
            $line = $i + 2;
            if (trim($raw, " \t;,") === '') {
                continue;
            }
            $row = [];
            foreach (str_getcsv($raw, $delimiter) as $col => $value) {
                if ($field = $headers[$col] ?? null) {
                    $row[$field] = trim((string) $value);
                }
            }

            $name = $row['name'] ?? '';
            $problems = [];
            if (mb_strlen($name) < 2 || mb_strlen($name) > 150) {
                $problems[] = __('catalog.import_bad_name');
            }
            $categoryId = $categories[$this->normalize($row['category'] ?? '')] ?? null;
            if (! $categoryId) {
                $problems[] = __('catalog.import_bad_category', ['category' => $row['category'] ?? '']);
            }
            $price = $this->amount($row['price'] ?? '');
            if (! $price || $price > 100000000) {
                $problems[] = __('catalog.import_bad_price');
            }
            $old = ($row['compare_at_price'] ?? '') === '' ? null : $this->amount($row['compare_at_price']);
            if ($old !== null && (! $price || $old <= $price)) {
                $problems[] = __('catalog.import_bad_old_price');
            }
            $stock = $this->amount($row['stock'] ?? '');
            if ($stock === null || $stock > 100000) {
                $problems[] = __('catalog.import_bad_stock');
            }
            if ($problems) {
                foreach ($problems as $message) {
                    $errors[] = ['line' => $line, 'message' => $message];
                }

                continue;
            }

            $attributes = [];
            foreach (self::ATTRIBUTES as $key) {
                if (($row[$key] ?? '') !== '') {
                    $attributes[$key] = mb_substr($row[$key], 0, 50);
                }
            }
            $key = mb_strtolower($name);
            $products[$key] ??= ['line' => $line, 'name' => $name, 'category_id' => $categoryId, 'description' => null, 'photos' => [], 'variants' => []];
            if (($row['description'] ?? '') !== '' && $products[$key]['description'] === null) {
                $products[$key]['description'] = mb_substr($row['description'], 0, 5000);
            }
            foreach (preg_split('/[\s|]+/', $row['photos'] ?? '', -1, PREG_SPLIT_NO_EMPTY) as $url) {
                if (preg_match('#^https?://#i', $url) && ! in_array($url, $products[$key]['photos'], true)) {
                    $products[$key]['photos'][] = $url;
                }
            }
            $products[$key]['variants'][] = ['attributes' => $attributes ?: null, 'price' => $price, 'compare_at_price' => $old, 'stock' => $stock];
        }

        foreach ($products as $product) {
            if (count($product['variants']) > 50) {
                $errors[] = ['line' => $product['line'], 'message' => __('catalog.import_too_many_variants', ['name' => $product['name']])];
            }
        }

        return ['products' => array_values($products), 'errors' => $errors];
    }

    /**
     * Télécharge les photos données par adresse (8 au plus) ; une photo qui échoue n'annule rien.
     *
     * @return list<string> avertissements
     */
    public function attachPhotos(Product $product, array $urls, ProductImageService $images): array
    {
        $warnings = [];
        $max = (int) config('kumpra.images.max_per_product');
        foreach (array_slice($urls, 0, $max) as $url) {
            $tmp = tempnam(sys_get_temp_dir(), 'kimg');
            try {
                if (! $this->publicUrl($url)) {
                    throw new \RuntimeException('private_host');
                }
                // pas de redirection : elle pourrait mener vers une adresse interne
                $response = Http::timeout(20)->withOptions(['sink' => $tmp, 'allow_redirects' => false])->get($url);
                $type = (string) $response->header('Content-Type');
                if (! $response->successful() || ! str_starts_with($type, 'image/')) {
                    throw new \RuntimeException('HTTP '.$response->status());
                }
                if (filesize($tmp) > config('kumpra.images.max_upload_kb') * 1024) {
                    throw new \RuntimeException('too_big');
                }
                $images->store($product, new UploadedFile($tmp, basename(parse_url($url, PHP_URL_PATH) ?: 'foto'), $type, null, true));
            } catch (Throwable) {
                $warnings[] = __('catalog.import_photo_failed', ['name' => $product->name, 'url' => Str::limit($url, 80)]);
            } finally {
                @unlink($tmp);
            }
        }

        return $warnings;
    }

    /** Adresse publique uniquement : jamais le serveur lui-même ni un réseau interne (protection SSRF). */
    public function publicUrl(string $url): bool
    {
        $host = parse_url($url, PHP_URL_HOST);
        if (! is_string($host) || $host === '' || ! preg_match('#^https?://#i', $url)) {
            return false;
        }
        $ips = filter_var($host, FILTER_VALIDATE_IP) ? [$host] : (gethostbynamel($host) ?: []);
        if (app()->runningUnitTests() && str_ends_with($host, '.test')) {
            return true; // domaines fictifs des tests (Http::fake)
        }

        return $ips !== [] && collect($ips)->every(fn ($ip) => filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_NO_PRIV_RANGE | FILTER_FLAG_NO_RES_RANGE) !== false);
    }

    /** Modèle à ouvrir dans Excel : en-têtes et deux exemples (séparateur « ; », BOM pour les accents). */
    public function template(): string
    {
        $rows = [
            ['nome', 'categoria', 'descricao', 'variante', 'cor', 'tamanho', 'preco', 'preco_antigo', 'stock', 'fotos'],
            ['Tecno Spark 20', 'telemoveis', 'Ecrã 6,6", 128 GB, garantia 6 meses', '128 GB', 'Preto', '', '72000', '80000', '5', 'https://exemplo.com/spark-preto.jpg'],
            ['Tecno Spark 20', 'telemoveis', '', '128 GB', 'Azul', '', '72000', '80000', '3', ''],
            ['Vestido pano di pinti', 'moda', 'Feito à mão em Bissau', '', '', 'M', '12500', '', '4', ''],
        ];
        $out = fopen('php://temp', 'r+');
        foreach ($rows as $row) {
            fputcsv($out, $row, ';');
        }
        rewind($out);

        return "\xEF\xBB\xBF".stream_get_contents($out);
    }

    /** @return array<string, int> nom ou slug normalisé → id (catégories actives) */
    private function categories(): array
    {
        $map = [];
        foreach (Category::where('is_active', true)->get() as $category) {
            $map[$this->normalize($category->slug)] = $category->id;
            foreach ((array) $category->name as $name) {
                $map[$this->normalize((string) $name)] ??= $category->id;
            }
        }

        return $map;
    }

    private function delimiter(string $header): string
    {
        $counts = [';' => substr_count($header, ';'), ',' => substr_count($header, ','), "\t" => substr_count($header, "\t")];
        arsort($counts);

        return array_key_first($counts);
    }

    private function normalize(string $value): string
    {
        return trim(preg_replace('/[^a-z0-9]+/', '_', Str::lower(Str::ascii(trim($value)))) ?? '', '_');
    }

    /** « 95 000 », « 95.000 FCFA » → 95000 ; vide ou non numérique → null. */
    private function amount(string $value): ?int
    {
        $digits = preg_replace('/\D/', '', $value);

        return $digits === '' ? null : (int) $digits;
    }
}
