import 'server-only';

/** Modèle de démonstration (même contenu que l'API) quand il n'y a pas d'API. */
const DEMO_TEMPLATE = '﻿nome;categoria;descricao;variante;cor;tamanho;preco;preco_antigo;stock;fotos\r\n'
  + 'Tecno Spark 20;telemoveis;"Ecrã 6,6"", 128 GB";128 GB;Preto;;72000;80000;5;\r\n'
  + 'Vestido pano di pinti;moda;Feito à mão em Bissau;;;M;12500;;4;\r\n';

export async function csvDownload(res: Response | null): Promise<Response> {
  if (res && !res.ok) return new Response('Erro', { status: res.status });
  const body = res ? await res.arrayBuffer() : DEMO_TEMPLATE;
  return new Response(body, {
    headers: {
      'Content-Type': 'text/csv; charset=UTF-8',
      'Content-Disposition': 'attachment; filename="kumpra-produtos.csv"',
      'Cache-Control': 'no-store',
    },
  });
}
