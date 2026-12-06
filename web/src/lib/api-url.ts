/** API_URL accepte l'adresse du serveur (« https://api.kumpra.gw ») ou celle de l'API (« …/api/v1 »), comme les apps mobiles. */
export function apiBaseUrl(value: string | undefined): string {
  const url = (value ?? '').trim().replace(/\/+$/, '');
  if (url === '') return '';
  return url.endsWith('/api/v1') ? url : `${url}/api/v1`;
}
