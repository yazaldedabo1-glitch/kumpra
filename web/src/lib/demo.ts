// Données de démonstration (mêmes produits que l'app client Flutter).
import type { Product, Review } from './catalog.ts';

export const demoCategories = [
  { id: 1, slug: 'telemoveis', icon: 'phone', names: { pt: 'Telemóveis', kea: 'Telefoni', fr: 'Téléphones' } },
  { id: 2, slug: 'moda', icon: 'moda', names: { pt: 'Moda', kea: 'Ropa', fr: 'Mode' } },
  { id: 3, slug: 'cosmeticos', icon: 'beleza', names: { pt: 'Beleza', kea: 'Beleza', fr: 'Beauté' } },
  { id: 4, slug: 'eletrodomesticos', icon: 'casa', names: { pt: 'Casa', kea: 'Kasa', fr: 'Maison' } },
];

export const demoProducts: Product[] = [
  {
    id: 1, slug: "samsung-galaxy-a15", name: "Samsung Galaxy A15 · 128 GB", categorySlug: "telemoveis",
    description: "Ecrã 6,5\", bateria 5000 mAh, dual SIM. Garantia de 6 meses na loja.",
    shop: { slug: "loja-djassi", name: "Loja Djassi", neighborhood: "Bandim", rating: 4.6, reviews: 38, sales: 120 },
    variants: [{ id: 11, label: "Preto", price: 95000, compareAtPrice: null, stock: 4 }, { id: 12, label: "Azul", price: 95000, compareAtPrice: null, stock: 2 }, { id: 13, label: "Verde", price: 97000, compareAtPrice: null, stock: 0 }],
    images: [],
  },
  {
    id: 2, slug: "tecno-spark-20", name: "Tecno Spark 20", categorySlug: "telemoveis", rating: { average: 5, count: 1 },
    description: "128 GB, câmara 50 MP, carregador incluído.",
    shop: { slug: "loja-djassi", name: "Loja Djassi", neighborhood: "Bandim", rating: 4.6, reviews: 38, sales: 120 },
    variants: [{ id: 21, label: "Preto", price: 72000, compareAtPrice: 80000, stock: 6 }],
    images: [],
  },
  {
    id: 3, slug: "capa-silicone", name: "Capa silicone + película", categorySlug: "telemoveis",
    description: "Para Samsung A15 e Tecno Spark 20.",
    shop: { slug: "loja-djassi", name: "Loja Djassi", neighborhood: "Bandim", rating: 4.6, reviews: 38, sales: 120 },
    variants: [{ id: 31, label: "A15", price: 2500, compareAtPrice: null, stock: 20 }, { id: 32, label: "Spark 20", price: 2500, compareAtPrice: null, stock: 15 }],
    images: [],
  },
  {
    id: 4, slug: "vestido-pano-di-pinti", name: "Vestido pano di pinti", categorySlug: "moda",
    description: "Tecido tradicional tecido à mão em Bissau. Feito por encomenda em 3 dias.",
    shop: { slug: "mindjer-moda", name: "Mindjer Moda", neighborhood: "Pluba", rating: 4.8, reviews: 52, sales: 210 },
    variants: [{ id: 41, label: "S", price: 12500, compareAtPrice: null, stock: 3 }, { id: 42, label: "M", price: 12500, compareAtPrice: null, stock: 5 }, { id: 43, label: "L", price: 13500, compareAtPrice: null, stock: 2 }],
    images: [],
  },
  {
    id: 5, slug: "camisa-wax", name: "Camisa wax homem", categorySlug: "moda",
    description: "Algodão, manga curta.",
    shop: { slug: "mindjer-moda", name: "Mindjer Moda", neighborhood: "Pluba", rating: 4.8, reviews: 52, sales: 210 },
    variants: [{ id: 51, label: "M", price: 8000, compareAtPrice: null, stock: 4 }, { id: 52, label: "L", price: 8000, compareAtPrice: null, stock: 4 }, { id: 53, label: "XL", price: 8500, compareAtPrice: null, stock: 1 }],
    images: [],
  },
  {
    id: 6, slug: "sandalias-couro", name: "Sandálias de couro", categorySlug: "moda",
    description: "Couro local, sola reforçada.",
    shop: { slug: "mindjer-moda", name: "Mindjer Moda", neighborhood: "Pluba", rating: 4.8, reviews: 52, sales: 210 },
    variants: [{ id: 61, label: "40", price: 7500, compareAtPrice: null, stock: 3 }, { id: 62, label: "42", price: 7500, compareAtPrice: null, stock: 0 }],
    images: [],
  },
  {
    id: 7, slug: "creme-karite", name: "Creme corporal karité", categorySlug: "cosmeticos", rating: { average: 4.5, count: 2 },
    description: "Manteiga de karité pura, 250 ml.",
    shop: { slug: "bonita-beleza", name: "Bonita Beleza", neighborhood: "Cuntum", rating: 4.5, reviews: 19, sales: 64 },
    variants: [{ id: 71, label: "250 ml", price: 3500, compareAtPrice: null, stock: 25 }],
    images: [],
  },
  {
    id: 8, slug: "oleo-coco", name: "Óleo de coco para cabelo", categorySlug: "cosmeticos",
    description: "Prensado a frio, 200 ml.",
    shop: { slug: "bonita-beleza", name: "Bonita Beleza", neighborhood: "Cuntum", rating: 4.5, reviews: 19, sales: 64 },
    variants: [{ id: 81, label: "200 ml", price: 2000, compareAtPrice: null, stock: 30 }],
    images: [],
  },
  {
    id: 9, slug: "ventoinha-pe-40", name: "Ventoinha de pé 40 cm", categorySlug: "eletrodomesticos",
    description: "3 velocidades, silenciosa. Funciona com gerador.",
    shop: { slug: "casa-fidjus", name: "Casa Fidjus", neighborhood: "Bissau Velho", rating: 4.3, reviews: 11, sales: 40 },
    variants: [{ id: 91, label: "Branca", price: 18000, compareAtPrice: null, stock: 7 }],
    images: [],
  },
  {
    id: 10, slug: "panela-pressao", name: "Panela de pressão 7 L", categorySlug: "eletrodomesticos",
    description: "Alumínio, para gás e carvão.",
    shop: { slug: "casa-fidjus", name: "Casa Fidjus", neighborhood: "Bissau Velho", rating: 4.3, reviews: 11, sales: 40 },
    variants: [{ id: 101, label: "7 L", price: 14500, compareAtPrice: null, stock: 5 }],
    images: [],
  },
];

// Avis de démonstration (mêmes que l'app client).
export const demoReviews: Record<string, Review[]> = {
  'creme-karite': [
    { id: 1, rating: 5, author: 'Fatumata C.', comment: 'Creme muito bom, cheira bem. Chegou no dia seguinte.', createdAt: '2026-11-28T10:00:00Z' },
    { id: 2, rating: 4, author: 'Mamadu S.', comment: 'Bom produto, embalagem simples.', createdAt: '2026-11-20T10:00:00Z' },
  ],
  'tecno-spark-20': [{ id: 3, rating: 5, author: 'Iaia B.', comment: 'Telefone novo, com garantia. O vendedor ligou antes de enviar.', createdAt: '2026-11-30T10:00:00Z' }],
};
