// Types des réponses de l'API Laravel utilisées par l'espace vendeur et l'admin.
export type Role = 'customer' | 'seller' | 'courier' | 'admin';
export type ShopStatus = 'pending' | 'verified' | 'rejected' | 'suspended';
export type ProductStatus = 'draft' | 'pending_review' | 'active' | 'rejected' | 'archived';
export type OrderStatus = 'pending' | 'confirmed' | 'preparing' | 'out_for_delivery' | 'delivered' | 'cancelled' | 'returned';
export type ItemStatus = 'pending' | 'confirmed' | 'ready' | 'delivered' | 'cancelled';
export type DeliveryStatus = 'pending' | 'assigned' | 'picked_up' | 'delivered' | 'failed';

export interface User { id: number; phone: string; name: string | null; email?: string | null; role: Role; locale: string; has_password?: boolean; is_owner?: boolean; is_active?: boolean }

export interface Shop {
  id: number; name: string; slug: string; description: string | null; phone: string | null; whatsapp: string | null;
  neighborhood: string | null; status: ShopStatus; status_reason: string | null; verified_at: string | null;
  owner?: User; created_at: string;
  /** dossier d'identité : vendeur lui-même et admin seulement */
  identity?: ShopIdentity;
  /** contrat vendeur accepté (dernière version), même visibilité que le dossier */
  contract?: SellerAgreement | null;
}

export interface SellerAgreement {
  version: string; current: boolean; locale: string; signer_name: string; phone: string;
  accepted_at: string; ip: string | null; channel: string | null; body_sha256: string;
}
export interface SellerContract {
  version: string; texts: Record<string, { title: string; body: string }>;
  accepted: SellerAgreement | null; needs_acceptance: boolean;
}

export type IdentityDocumentType = 'national_id' | 'passport';
export type IdentityPart = 'document_type' | 'front' | 'back' | 'selfie';
export interface ShopIdentity {
  document_type: IdentityDocumentType | null; document_number: string | null;
  has_front: boolean; has_back: boolean; has_selfie: boolean;
  complete: boolean; missing: IdentityPart[]; submitted_at: string | null; updated_at: string | null;
}

export interface ApiVariant { id?: number; sku?: string | null; attributes: Record<string, string> | null; price: number; compare_at_price: number | null; stock: number }

export interface SellerProduct {
  id: number; slug: string; name: string; description: string | null; status: ProductStatus; status_reason: string | null;
  price_from: number | null; in_stock: boolean; category: { id: number; slug: string; name: string } | null;
  shop?: { id: number; name: string; neighborhood: string | null };
  images: { id: number; url: string; thumb_url: string }[]; variants: ApiVariant[];
  /** nombre de clients qui l'ont en favori (jamais qui) */
  favorites_count?: number;
}

export interface RestockLine {
  variant_id: number; product_id: number; product_name: string; product_status: ProductStatus;
  attributes: Record<string, string> | null; stock: number; sold_30d: number;
}

export interface SellerOrderItem { id: number; product_name: string; variant_attributes: Record<string, string> | null; unit_price: number; quantity: number; line_total: number; status: ItemStatus }
export interface SellerOrder {
  reference: string; status: OrderStatus; payment_method: string; delivery_neighborhood: string;
  items: SellerOrderItem[]; shop_total: number; commission: number; net: number; created_at: string;
}

export interface AdminOrder {
  reference: string; status: OrderStatus; payment_method: string; subtotal: number; delivery_fee: number; total: number;
  delivery_address: { neighborhood: string; landmark: string; phone: string };
  customer?: { name: string | null; phone: string };
  shops: { shop: { id: number; name?: string }; items: (SellerOrderItem & { attributes: Record<string, string> | null })[] }[];
  delivery?: { status: DeliveryStatus; cash_to_collect: number; delivered_at: string | null; courier?: { id: number; name: string | null } | null };
  cancellation_reason: string | null; created_at: string;
  /** Arrivée prévue chez le client (absente une fois la commande terminée). */
  eta?: { from: string; to: string };
}

/** Délai de livraison d'un quartier, réglé par l'admin. */
export interface DeliveryZone {
  id: number; neighborhood: string; min_minutes: number; max_minutes: number; ride_minutes: number; position: number; is_active: boolean;
}

export interface Courier extends User {
  active_deliveries: number; cash_in_hand: number;
  zones?: string[]; to_collect?: number; delivered_today?: number; last_activity_at?: string | null;
}
/** Fiche admin d'un livreur. */
export interface CourierDetail extends User {
  is_active: boolean;
  stats: { active: number; to_collect: number; cash_in_hand: number; delivered_today: number; delivered_7d: number; delivered_total: number; failed_total: number; avg_minutes: number | null };
  zones: { neighborhood: string; count: number }[];
  active: { id: number; reference: string; status: DeliveryStatus; neighborhood: string; landmark: string; phone: string; latitude: number | null; longitude: number | null;
    payment_method: string; cash_to_collect: number; shops: string[]; assigned_at: string | null; picked_up_at: string | null }[];
  history: { id: number; reference: string; status: DeliveryStatus; neighborhood: string; cash_to_collect: number; cash_collected: number | null;
    reconciled_at: string | null; failure_reason: string | null; at: string | null }[];
}

/** Rapprochement du cash : une ligne par livreur et par jour (GET /admin/cash/daily). */
export interface CashDay {
  day: string; courier: { id: number; name: string | null; phone: string } | null;
  deliveries: number; expected: number; collected: number; difference: number; pending_deliveries: number; pending_amount: number;
}

export interface CashDelivery {
  id: number; order_reference: string; cash_to_collect: number; cash_collected: number | null; delivered_at: string | null;
  /** Preuve de remise : code du client juste (true), faux (false), absent (null). */
  code_confirmed?: boolean | null;
  courier: { id: number; name: string | null; phone: string } | null; customer: { name: string | null; phone: string };
}

export interface AdminReview {
  id: number; rating: number; comment: string | null; status: 'published' | 'hidden'; verified_purchase: boolean;
  author: { id: number; name: string | null; phone: string }; product?: { id: number; slug: string; name: string }; created_at: string;
}

export interface Dashboard {
  date: string;
  /** Période affichée (un seul jour : from = to = date). */
  from: string;
  to: string;
  /** Graphique : un point par jour, ou par mois (« 2026-12 ») pour une longue période. */
  series_unit: 'day' | 'month';
  today: { orders: number; cancelled: number; sales: number; delivery_fees: number; commission: number; delivered: number; failed: number; cash_collected: number };
  now: { waiting_seller: number; to_assign: number; on_the_way: number; cash_in_hand: number; pending_shops: number; pending_products: number; low_reviews: number };
  late: { order_id: number; reference: string; status: OrderStatus; total: number; reason: 'seller' | 'assign' | 'delivery'; since: string; minutes: number }[];
  week: { date: string; orders: number; sales: number }[];
}

export interface PayoutBalance {
  shop: { id: number; name: string; phone: string | null; whatsapp: string | null };
  items: number; gross: number; commission: number; net: number; awaiting_cash: number;
}
export interface Payout {
  id: number; shop?: { id: number; name: string; phone: string | null }; period_start: string | null; period_end: string | null;
  gross_amount: number; commission_amount: number; net_amount: number; status: 'pending' | 'paid';
  method: 'cash' | 'orange_money' | null; reference: string | null; paid_at: string | null; items_count?: number; created_at: string;
}
export interface SellerPayouts {
  balance: { net: number; gross: number; commission: number; awaiting_cash: number; pending_payouts: number };
  payouts: Payout[];
}

export interface Category { id: number; slug: string; name: string; children?: Category[] }

/** Catégorie vue par l'admin : noms dans les trois langues, ordre, activation, nombre de produits. */
export interface AdminCategory {
  id: number; parent_id: number | null; slug: string; name: string; names: Partial<Record<'pt' | 'kea' | 'fr', string>>;
  icon: string | null; position: number; is_active: boolean; products_count?: number;
}

export type BannerLink = 'none' | 'category' | 'product' | 'search';
export interface Banner {
  id: number; title: string; subtitle: string | null; cta: string | null; color: string; image_url: string | null;
  link_type: BannerLink; link_value: string | null; position: number; is_active: boolean; starts_at: string | null; ends_at: string | null;
  /** « seller » : créée automatiquement par la promotion d'un vendeur (texte et photo tirés du produit) */
  source?: 'admin' | 'seller'; product_id?: number | null;
}

export interface Page<T> { data: T[]; meta?: { current_page: number; last_page: number; total: number } }
