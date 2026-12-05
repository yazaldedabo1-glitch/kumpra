// Réglages publics du site (variables d'environnement, voir .env.example).
export const siteUrl = (process.env.SITE_URL ?? 'http://localhost:3000').replace(/\/$/, '');
export const whatsappNumber = process.env.WHATSAPP_NUMBER ?? '245955000000';
export const androidAppUrl = process.env.ANDROID_APP_URL ?? '';
