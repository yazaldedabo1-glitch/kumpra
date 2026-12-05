/// Modèles alignés sur les réponses de l'API Laravel (/api/v1).
class Category {
  const Category({required this.id, required this.slug, required this.names, required this.icon, this.parentId});

  final int id;
  final String slug;
  final Map<String, String> names;
  final String icon;
  final int? parentId;

  String name(String locale) => names[locale] ?? names['pt'] ?? slug;
}

class Shop {
  const Shop({required this.id, required this.name, required this.neighborhood, required this.rating, required this.reviews, required this.sales, required this.whatsapp});

  final int id;
  final String name;
  final String neighborhood;
  final double rating;
  final int reviews;
  final int sales;
  final String whatsapp;
}

class Variant {
  const Variant({required this.id, required this.label, required this.price, required this.stock, this.compareAtPrice});

  final int id;
  final String label;
  final int price;
  final int? compareAtPrice;
  final int stock;
}

class Product {
  const Product({required this.id, required this.slug, required this.name, required this.description, required this.categoryId, required this.shop, required this.variants, required this.photos});

  final int id;
  final String slug;
  final String name;
  final String description;
  final int categoryId;
  final Shop shop;
  final List<Variant> variants;
  final int photos;

  int get priceFrom => variants.map((v) => v.price).reduce((a, b) => a < b ? a : b);
  bool get inStock => variants.any((v) => v.stock > 0);
}

class CartLine {
  CartLine({required this.product, required this.variant, required this.quantity});

  final Product product;
  final Variant variant;
  int quantity;

  int get total => variant.price * quantity;
}

class DeliveryAddress {
  const DeliveryAddress({required this.neighborhood, required this.landmark, required this.phone, required this.latitude, required this.longitude, required this.hasWhatsapp});

  final String neighborhood;
  final String landmark;
  final String phone;
  final double latitude;
  final double longitude;
  final bool hasWhatsapp;
}

enum PaymentMethod { cashOnDelivery, orangeMoney }

class PlacedOrder {
  const PlacedOrder({required this.reference, required this.total, required this.address, required this.method, required this.shops});

  final String reference;
  final int total;
  final DeliveryAddress address;
  final PaymentMethod method;
  final int shops;
}
